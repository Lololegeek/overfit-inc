class_name VrDrive
extends Node3D
## Au volant, dans le casque : un vrai habitacle, un volant qu'on empoigne, un
## levier qui règle l'allure et y reste (`CruiseLever`), pour garder les deux
## mains sur le volant. Les gâchettes et les joysticks marchent aussi.

const RIM_REACH: float = 0.09
## Une main qui s'éloigne à ce point de la jante l'a lâchée.
const RIM_LOST: float = 0.24
const MAX_TURN: float = 2.3
## Le volant lâché revient au centre (radians par seconde).
const RETURN_SPEED: float = 4.0
## Course de la main pour un levier à fond : le pommeau suit les doigts.
const LEVER_TRAVEL: float = 0.07
const KNOB: Vector3 = Vector3(0, 0.17, 0)
const LEVER_REACH: float = 0.12
const HUB_RADIUS: float = 0.05
## Plus aucune main sur les commandes : le levier revient au point mort.
const HANDS_OFF: float = 4.0
## Joystick ou frein : au-delà, il commande à la place du levier.
const OVERRIDE: float = 0.15
const SPEED_SICKNESS: float = 0.55
const TURN_SICKNESS: float = 0.8

var car: OverfitCar = null
var turn: float = 0.0
var lever: CruiseLever = CruiseLever.new()
var _rig: VrRig
var _canvas: SubViewport
## Construit la première fois qu'on prend le volant.
var _cabin: CarCabin = null
var _leave: VrPushButton
var _grip: Dictionary[int, float] = {}
## Place de chaque main sur la jante, volant droit : elle tourne avec lui.
var _place: Dictionary[int, float] = {}
var _worn: Array[VrHandPose] = [VrHandPose.new(0), VrHandPose.new(1)]
var _lever_hand: VrHand = null
var _lever_start: float = 0.0
var _hands_off: float = 0.0
var _speed_label: Label3D
var _honking: bool = false


func setup(rig: VrRig, canvas: SubViewport) -> void:
	name = "Drive"
	_rig = rig
	_canvas = canvas


func is_driving() -> bool:
	return car != null


func enter(vehicle: OverfitCar) -> void:
	car = vehicle
	turn = 0.0
	lever.reset()
	_hands_off = 0.0
	car.crashed.connect(_on_crashed)
	if _cabin == null:
		_build_cabin()
	_cabin.visible = true
	_cabin.reparent(car, false)
	car.show_shell(false)
	VrDetail.set_driving(car.get_parent(), true)
	_rig.sit(_cabin.seat, true)
	_rig.blackout.blink()


func leave() -> void:
	if car == null:
		return
	for hand: VrHand in _rig.hands:
		hand.worn = null
		if hand.busy == self:
			hand.busy = null
	_grip.clear()
	_lever_hand = null
	_steer(0.0, 0.0)
	if is_instance_valid(car):
		car.crashed.disconnect(_on_crashed)
		car.show_shell(true)
		VrDetail.set_driving(car.get_parent(), false)
		_cabin.reparent(self, false)
		_cabin.visible = false
	car = null
	_rig.get_up()
	_rig.blackout.blink()


func advance(delta: float) -> void:
	if not is_driving():
		return
	if not _rig.is_seated():
		_rig.sit(_cabin.seat, true)
	var twist: float = 0.0
	var holding: int = 0
	for hand: VrHand in _rig.hands:
		if _hold_wheel(hand):
			holding += 1
			var angle: float = _angle_on_wheel(hand.pinch_point())
			twist += angle_difference(_grip[hand.side], angle)
			_grip[hand.side] = angle
		else:
			_hold_lever(hand)
	if holding > 0:
		turn = clampf(turn + twist / float(holding), -MAX_TURN, MAX_TURN)
	else:
		turn = move_toward(turn, 0.0, RETURN_SPEED * delta)
	_cabin.turn_wheel(turn)
	_cabin.set_lever(lever.position)
	_show_lever_speed()
	_dress_hands()
	_hands_off = 0.0 if holding > 0 or _lever_hand != null else _hands_off + delta
	if _hands_off > HANDS_OFF:
		lever.reset()
	var stick: Vector2 = _rig.other_hand().stick()
	_steer(clampf(-turn / (MAX_TURN * 0.85) + stick.x, -1.0, 1.0), _pedal(stick.y))
	_press_things()
	_cabin.show_speed(car.kmh(), delta)


## Mouvement ressenti, de 0 à 1 : la vitesse compte un peu, les virages beaucoup.
func motion() -> float:
	if not is_driving():
		return 0.0
	return clampf(absf(car.physics.speed) / CarPhysics.MAX_SPEED * SPEED_SICKNESS + absf(car.physics.yaw_rate) * TURN_SICKNESS, 0.0, 1.0)


## Le pied : gâchette droite pour accélérer, gauche pour freiner, ou joystick.
## Sinon, le levier tient l'allure ; freiner le ramène au point mort.
func _pedal(stick: float) -> float:
	var pushed: float = stick
	if not _rig.right.is_bare():
		pushed += _rig.right.trigger() if not _is_working(_rig.right) else 0.0
	if not _rig.left.is_bare():
		pushed -= _rig.left.trigger() if not _is_working(_rig.left) else 0.0
	if pushed < -OVERRIDE and _lever_hand == null:
		lever.reset()
	if absf(pushed) > OVERRIDE:
		return clampf(pushed, -1.0, 1.0)
	return lever.pedal(car.physics.speed)


## La gâchette sert aussi à pincer : sur le levier, ce n'est pas une pédale.
func _is_working(hand: VrHand) -> bool:
	return _lever_hand == hand


## L'allure demandée s'affiche au-dessus du levier tant qu'on le tient.
func _show_lever_speed() -> void:
	_speed_label.visible = _lever_hand != null
	if _speed_label.visible:
		_speed_label.text = lever.label()


func _on_crashed(_speed_kmh: int) -> void:
	lever.reset()


## Une main qui tient le volant est dessinée refermée sur la jante, et tourne
## avec elle : on voit ce qu'on tient, même si la vraie main dérive un peu.
func _dress_hands() -> void:
	for hand: VrHand in _rig.hands:
		if not _grip.has(hand.side):
			hand.worn = null
			continue
		var to_hand: Transform3D = hand.global_transform.affine_inverse() * car.global_transform
		var wheel: Transform3D = to_hand * CarCabin.wheel_frame()
		RimGrip.apply(_worn[hand.side], wheel, _place[hand.side] + turn, hand.pose.joints[VrHandPose.WRIST])
		hand.worn = _worn[hand.side]


## Tourner le volant vers la gauche donne un angle positif, vu du conducteur.
func _hold_wheel(hand: VrHand) -> bool:
	if hand.busy == self and _grip.has(hand.side):
		if hand.grab.held and hand.pose.valid and _off_rim(hand) < RIM_LOST:
			return true
		_grip.erase(hand.side)
		hand.busy = null
		return false
	if not hand.is_free() or not hand.grab.held:
		return false
	if _off_rim(hand) > RIM_REACH:
		return false
	hand.busy = self
	_grip[hand.side] = _angle_on_wheel(hand.pinch_point())
	_place[hand.side] = _grip[hand.side] - turn
	hand.pulse()
	return true


## Distance des doigts à la jante, en mètres.
func _off_rim(hand: VrHand) -> float:
	var local: Vector3 = _on_wheel(hand.pinch_point())
	return Vector2(Vector2(local.x, local.z).length() - CarCabin.WHEEL_RADIUS, local.y).length()


func _hold_lever(hand: VrHand) -> void:
	var along: float = (car.global_transform.affine_inverse() * hand.pinch_point()).z if hand.pose.valid else 0.0
	if _lever_hand == hand:
		if hand.grab.held and hand.pose.valid:
			if lever.move_to((along - _lever_start) / LEVER_TRAVEL):
				hand.pulse(0.3, 0.02)
			return
		_lever_hand = null
		hand.busy = null
	elif _lever_hand == null and hand.is_free() and hand.grab.started:
		if hand.pinch_point().distance_to(knob()) < LEVER_REACH:
			_lever_hand = hand
			_lever_start = along - lever.position * LEVER_TRAVEL
			hand.busy = self
			hand.pulse()


## Pommeau du levier, là où il est en ce moment (repère du monde).
func knob() -> Vector3:
	return _cabin.lever.global_transform * KNOB


func _press_things() -> void:
	var fingers: Array[Vector3] = []
	var honk: bool = false
	for hand: VrHand in _rig.hands:
		if not hand.is_free():
			continue
		fingers.append(hand.finger())
		for tip: Vector3 in [hand.finger(), hand.point(VrHandPose.PALM)]:
			var local: Vector3 = _on_wheel(tip)
			honk = honk or (Vector2(local.x, local.z).length() < HUB_RADIUS and absf(local.y) < 0.035)
	if honk and not _honking:
		_send(InputActions.HORN)
	_honking = honk
	_leave.push(fingers)


func _steer(right: float, ahead: float) -> void:
	var strength: Dictionary[StringName, float] = {
		InputActions.MOVE_LEFT: maxf(-right, 0.0), InputActions.MOVE_RIGHT: maxf(right, 0.0),
		InputActions.MOVE_FORWARD: maxf(ahead, 0.0), InputActions.MOVE_BACK: maxf(-ahead, 0.0),
	}
	for action: StringName in strength:
		if strength[action] > 0.02:
			Input.action_press(action, strength[action])
		elif Input.is_action_pressed(action):
			Input.action_release(action)


func _send(action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	_canvas.push_input(event)


# --- Géométrie --------------------------------------------------------------------------

func _on_wheel(at: Vector3) -> Vector3:
	return CarCabin.wheel_frame().affine_inverse() * (car.global_transform.affine_inverse() * at)


func _angle_on_wheel(at: Vector3) -> float:
	var local: Vector3 = _on_wheel(at)
	return atan2(local.x, local.z)


func _build_cabin() -> void:
	_cabin = CarCabin.create(car.paint())
	add_child(_cabin)
	_leave = VrPushButton.create("SORTIR", Color(1.0, 0.7, 0.2), 0.024)
	_leave.pressed.connect(func() -> void: _send(InputActions.INTERACT))
	_leave.lay_label()
	_leave.position = Vector3(0.137, 0.843, 0.378)
	_leave.rotation = Vector3(1.75, PI, 0)
	_cabin.add_child(_leave)
	_speed_label = Label3D.new()
	_speed_label.name = "LeverSpeed"
	_speed_label.font = UiKit.FONT_BLACK
	_speed_label.font_size = 48
	_speed_label.outline_size = 14
	_speed_label.pixel_size = 0.00045
	_speed_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speed_label.no_depth_test = true
	_speed_label.position = CarCabin.LEVER_AT + KNOB + Vector3(0, 0.1, 0)
	_cabin.add_child(_speed_label)
