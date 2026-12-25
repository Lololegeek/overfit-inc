class_name VrHandTravel
extends Node
## Se déplacer en pinçant dans le vide. La main de la montre est un joystick
## invisible : on la pousse, on marche dans cette direction, plus loin on court.
## L'autre main tourne quand on la tire de côté, ou lance la téléportation quand
## elle vise le sol. Le premier geste reconnu décide, et le reste jusqu'au bout :
## viser le sol ne fait plus tourner par accident.

enum Mode { NONE, UNDECIDED, WALK, TURN, TELEPORT }

## Écart de côté (mètres) qui choisit de tourner, durée qui choisit de viser.
const TURN_FROM: float = 0.05
const AIM_AFTER: float = 0.2
## Un cran part à SNAP_ON, se réarme à SNAP_OFF, et se répète si l'on insiste.
const SNAP_ON: float = 0.07
const SNAP_OFF: float = 0.04
const SNAP_AGAIN: float = 0.5
## Le suivi des mains perd parfois le pincement un instant : on continue.
const GRACE: float = 0.16
const WALK_HELP: String = "Poussez pour marcher,\nplus loin pour courir"
const TURN_HELP: String = "Tirez de côté pour tourner"

## Réglage : faux, les deux mains téléportent et tournent, aucune ne marche.
var walking_hand: bool = true
var modes: Array[Mode] = [Mode.NONE, Mode.NONE]
var sticks: Array[VrAirStick] = [VrAirStick.new(), VrAirStick.new()]
var views: Array[VrAirStickView] = [VrAirStickView.new(), VrAirStickView.new()]
var _rig: VrRig
var _locomotion: VrLocomotion
var _seconds: Array[float] = [0.0, 0.0]
var _lost: Array[float] = [0.0, 0.0]
var _snapped: float = 0.0


func setup(rig: VrRig, locomotion: VrLocomotion) -> void:
	name = "HandTravel"
	_rig = rig
	_locomotion = locomotion
	for view: VrAirStickView in views:
		add_child(view)


## Vrai si pincer avec cette main sert d'abord à marcher.
func is_walker(hand: VrHand) -> bool:
	return walking_hand and hand.is_bare() and hand == _rig.other_hand()


func is_dragging(hand: VrHand) -> bool:
	return modes[hand.side] != Mode.NONE


func begin(hand: VrHand) -> void:
	modes[hand.side] = Mode.WALK if is_walker(hand) else Mode.UNDECIDED
	_seconds[hand.side] = 0.0
	_lost[hand.side] = 0.0
	_snapped = 0.0
	sticks[hand.side].start(hand.pose.pinch_point())


func drag(hand: VrHand, delta: float) -> void:
	var side: int = hand.side
	if not hand.pinch.held:
		_lost[side] += delta
		if modes[side] == Mode.TELEPORT:
			_locomotion.land(hand)
			finish(hand)
		elif _lost[side] > GRACE or modes[side] == Mode.UNDECIDED:
			finish(hand)
		return
	_lost[side] = 0.0
	_seconds[side] += delta
	sticks[side].move(hand.pose.pinch_point(), delta)
	match modes[side]:
		Mode.UNDECIDED:
			_decide(hand)
		Mode.WALK:
			views[side].draw(sticks[side], _rig.global_transform, sticks[side].push().length(), WALK_HELP, delta)
		Mode.TURN:
			_turn(hand, delta)
		Mode.TELEPORT:
			_locomotion.aim_floor(hand)


func finish(hand: VrHand) -> void:
	modes[hand.side] = Mode.NONE
	views[hand.side].put_away()


## Poussée de marche, vue par la tête, comme un joystick (y : devant). On va où
## la main pousse, même en regardant ailleurs.
func walk() -> Vector2:
	for side: int in 2:
		if modes[side] == Mode.WALK:
			var push: Vector3 = _seen(sticks[side].push())
			var strength: float = push.length()
			if strength <= 0.0:
				return Vector2.ZERO
			# La marche ignore les petites poussées des vrais joysticks ; ici
			# la zone morte est déjà passée, on part juste au-dessus.
			var least: float = InputMap.action_get_deadzone(InputActions.MOVE_FORWARD)
			return Vector2(push.x, -push.z) / strength * lerpf(least, 1.0, strength)
	return Vector2.ZERO


func is_running() -> bool:
	return (modes[0] == Mode.WALK and sticks[0].running) or (modes[1] == Mode.WALK and sticks[1].running)


## Poussée de rotation en continu, de -1 (gauche) à 1 (droite).
func turning() -> float:
	if not _locomotion.smooth:
		return 0.0
	for side: int in 2:
		if modes[side] == Mode.TURN:
			return clampf(_seen(sticks[side].push()).x, -1.0, 1.0)
	return 0.0


func _decide(hand: VrHand) -> void:
	if absf(_seen(sticks[hand.side].offset()).x) > TURN_FROM:
		modes[hand.side] = Mode.TURN
	elif _seconds[hand.side] > AIM_AFTER and _locomotion.sees_floor(hand):
		modes[hand.side] = Mode.TELEPORT


func _turn(hand: VrHand, delta: float) -> void:
	var stick: VrAirStick = sticks[hand.side]
	var across: float = _seen(stick.offset()).x
	views[hand.side].draw(stick, _rig.global_transform, absf(_seen(stick.push()).x), TURN_HELP, delta)
	if _locomotion.smooth:
		return
	_snapped = maxf(0.0, _snapped - delta)
	if absf(across) < SNAP_OFF:
		_snapped = 0.0
	elif absf(across) > SNAP_ON and _snapped <= 0.0:
		_snapped = SNAP_AGAIN
		_locomotion.snap(-signf(across))


## Du repère du casque à celui de la tête, à plat.
func _seen(way: Vector3) -> Vector3:
	return Basis(Vector3.UP, _rig.yaw() - _rig.rotation.y).inverse() * way
