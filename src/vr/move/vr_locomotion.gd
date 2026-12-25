class_name VrLocomotion
extends Node
## Se déplacer : joystick de la main non dominante pour marcher vers où l'on
## regarde, joystick de l'autre pour tourner, par crans ou en continu. À mains nues, on pince en visant le sol pour se
## téléporter, et on pince dans le vide en tirant de côté pour tourner. Marcher
## dans sa vraie pièce marche toujours.

## Rotation continue, joystick à fond (degrés par seconde).
const SMOOTH_DEGREES: float = 110.0
const STICK_ON: float = 0.65
const STICK_OFF: float = 0.35
## Zone morte de marche, et déplacement de la main (mètres) pour un cran.
const DEAD: float = 0.18
const DRAG_TURN: float = 0.09
const MOVES: Array[StringName] = [InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
		InputActions.MOVE_FORWARD, InputActions.MOVE_BACK]

## Réglages de confort (VrComfort).
var smooth: bool = false
var snap_degrees: float = 30.0
## Décor qui glisse sous le joueur en ce moment, de 0 à 1 (anti-nausée).
var motion: float = 0.0
var arcs: Array[VrArc] = [VrArc.new(), VrArc.new()]
var _rig: VrRig
var _turned: bool = false
var _throwing: bool = false
## Point de départ de la main qui tire pour tourner, par main.
var _drag: Dictionary[int, float] = {}


func setup(rig: VrRig) -> void:
	name = "Locomotion"
	_rig = rig
	for arc: VrArc in arcs:
		add_child(arc)


## `can_move` : à pied. `can_turn` : aucun écran n'occupe la main droite.
func advance(can_move: bool, can_turn: bool, delta: float) -> void:
	var walk: Vector2 = _rig.other_hand().stick() if can_move else Vector2.ZERO
	_walk(walk)
	motion = clampf(walk.length(), 0.0, 1.0) if walk.length() > DEAD else 0.0
	var stick: Vector2 = _rig.main_hand().stick()
	if smooth:
		if can_turn and absf(stick.x) > DEAD and absf(stick.x) > absf(stick.y):
			_rig.turn(-stick.x * deg_to_rad(SMOOTH_DEGREES) * delta)
			motion = maxf(motion, absf(stick.x))
	elif can_turn and not _turned and absf(stick.x) > STICK_ON and absf(stick.x) > absf(stick.y):
		_turned = true
		snap(-signf(stick.x))
	elif absf(stick.x) < STICK_OFF:
		_turned = false
	_stick_arc(stick, can_move)


## Un cran vers la gauche (1) ou la droite (-1).
func snap(way: float) -> void:
	_rig.turn(deg_to_rad(snap_degrees) * way)
	_rig.blackout.blink()


## La main pince sans rien viser : début du geste de déplacement.
func begin(hand: VrHand) -> void:
	hand.busy = self
	_drag[hand.side] = _across(hand)


## Suite du geste. Le relâcher téléporte si l'anneau est vert.
func drag(hand: VrHand) -> void:
	var arc: VrArc = arcs[hand.side]
	if not hand.pinch.held:
		if hand.pose.valid and arc.landing != Vector3.INF:
			go_to(arc.landing)
		_finish(hand)
		return
	if hand.aim_direction().y > 0.05:
		arc.put_away()
	else:
		_aim(arc, hand)
	var slide: float = _across(hand) - _drag[hand.side]
	if absf(slide) > DRAG_TURN and arc.landing == Vector3.INF:
		snap(signf(slide))
		_drag[hand.side] = _across(hand)


func go_to(point: Vector3) -> void:
	if _rig.player == null:
		return
	_rig.blackout.blink()
	_rig.player.teleport(point + Vector3.UP * 0.03, _rig.yaw())


func stop() -> void:
	motion = 0.0
	_walk(Vector2.ZERO)
	for hand: VrHand in _rig.hands:
		if hand.busy == self:
			_finish(hand)


func is_dragging(hand: VrHand) -> bool:
	return hand.busy == self and _drag.has(hand.side)


func _finish(hand: VrHand) -> void:
	_drag.erase(hand.side)
	arcs[hand.side].put_away()
	hand.busy = null


## Joystick de la main dominante poussé vers l'avant : la même téléportation, à la manette.
func _stick_arc(stick: Vector2, allowed: bool) -> void:
	var hand: VrHand = _rig.main_hand()
	var arc: VrArc = arcs[hand.side]
	if _throwing:
		if allowed and stick.length() > STICK_OFF:
			_aim(arc, hand)
			return
		if allowed and arc.landing != Vector3.INF:
			go_to(arc.landing)
		_throwing = false
		_finish(hand)
	elif allowed and stick.y > STICK_ON and stick.y > absf(stick.x) and hand.is_free():
		_throwing = true
		hand.busy = self


func _aim(arc: VrArc, hand: VrHand) -> void:
	var skip: Array[RID] = []
	if _rig.player != null:
		skip.append(_rig.player.get_rid())
	arc.throw_from(hand.aim_origin(), hand.aim_direction(), _rig.get_world_3d().direct_space_state, skip)


## Position latérale de la main vue par la tête : bouger tout le corps ne tourne pas.
func _across(hand: VrHand) -> float:
	return (_rig.global_transform.affine_inverse() * hand.pinch_point()).dot(Basis(Vector3.UP, _rig.yaw() - _rig.rotation.y).x)


func _walk(stick: Vector2) -> void:
	var push: Vector2 = stick if stick.length() > DEAD else Vector2.ZERO
	var strength: Array[float] = [maxf(-push.x, 0.0), maxf(push.x, 0.0), maxf(push.y, 0.0), maxf(-push.y, 0.0)]
	for i: int in MOVES.size():
		if strength[i] > 0.0:
			Input.action_press(MOVES[i], strength[i])
		elif Input.is_action_pressed(MOVES[i]):
			Input.action_release(MOVES[i])
