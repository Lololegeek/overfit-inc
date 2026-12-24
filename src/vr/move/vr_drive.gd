class_name VrDrive
extends Node3D
## Au volant, dans le casque : un vrai habitacle, un volant qu'on empoigne, un
## levier qu'on pousse pour avancer et qu'on tire pour reculer. Les gâchettes et
## les joysticks des manettes marchent aussi.

const EYES: Vector3 = Vector3(0.36, 1.12, -0.32)
const WHEEL_AT: Vector3 = Vector3(0.36, 0.80, 0.10)
const WHEEL_TILT: float = -62.0
const WHEEL_RADIUS: float = 0.17
const RIM_REACH: float = 0.09
const MAX_TURN: float = 1.75
## Le volant lâché revient au centre (radians par seconde).
const RETURN_SPEED: float = 4.0
const LEVER_AT: Vector3 = Vector3(-0.02, 0.56, 0.02)
const LEVER_TRAVEL: float = 0.09
const LEVER_REACH: float = 0.12
const HUB_RADIUS: float = 0.05

var car: OverfitCar = null
var turn: float = 0.0
var throttle: float = 0.0
var _rig: VrRig
var _canvas: SubViewport
## Construit la première fois qu'on prend le volant.
var _cabin: Node3D = null
var _seat: Node3D
var _wheel: Node3D
var _lever: Node3D
var _leave: VrPushButton
var _speed: Label3D
var _grip: Dictionary[int, float] = {}
var _lever_hand: VrHand = null
var _lever_start: float = 0.0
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
	throttle = 0.0
	if _cabin == null:
		_build_cabin()
	_cabin.visible = true
	_cabin.reparent(car, false)
	car.body().visible = false
	_rig.sit(_seat, true)
	_rig.blackout.blink()


func leave() -> void:
	if car == null:
		return
	for hand: VrHand in _rig.hands:
		if hand.busy == self:
			hand.busy = null
	_grip.clear()
	_lever_hand = null
	_steer(0.0, 0.0)
	if is_instance_valid(car):
		car.body().visible = true
		_cabin.reparent(self, false)
		_cabin.visible = false
	car = null
	_rig.get_up()
	_rig.blackout.blink()


func advance(delta: float) -> void:
	if not is_driving():
		return
	if not _rig.is_seated():
		_rig.sit(_seat, true)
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
	_wheel.transform = Transform3D(_wheel_basis() * Basis(Vector3.UP, turn), WHEEL_AT)
	_lever.rotation.x = throttle * 0.42
	var stick: Vector2 = _rig.left.stick()
	var pedal: float = _rig.right.trigger() - _rig.left.trigger() if not _rig.right.is_bare() else 0.0
	_steer(clampf(-turn / (MAX_TURN * 0.75) + stick.x, -1.0, 1.0), clampf(throttle + pedal + stick.y, -1.0, 1.0))
	_press_things()
	_speed.text = "%d" % absi(car.kmh())


## Tourner le volant vers la gauche donne un angle positif, vu du conducteur.
func _hold_wheel(hand: VrHand) -> bool:
	if hand.busy == self and _grip.has(hand.side):
		if hand.grab.held and hand.pose.valid:
			return true
		_grip.erase(hand.side)
		hand.busy = null
		return false
	if not hand.is_free() or not hand.grab.held:
		return false
	var local: Vector3 = _on_wheel(hand.pinch_point())
	var off_rim: float = Vector2(Vector2(local.x, local.z).length() - WHEEL_RADIUS, local.y).length()
	if off_rim > RIM_REACH:
		return false
	hand.busy = self
	_grip[hand.side] = _angle_on_wheel(hand.pinch_point())
	hand.pulse()
	return true


func _hold_lever(hand: VrHand) -> void:
	var along: float = (car.global_transform.affine_inverse() * hand.pinch_point()).z if hand.pose.valid else 0.0
	if _lever_hand == hand:
		if hand.grab.held and hand.pose.valid:
			throttle = clampf((along - _lever_start) / LEVER_TRAVEL, -1.0, 1.0)
			return
		# Levier à ressort : on lâche, la voiture ralentit toute seule.
		_lever_hand = null
		throttle = 0.0
		hand.busy = null
	elif _lever_hand == null and hand.is_free() and hand.grab.started:
		var knob: Vector3 = car.global_transform * (LEVER_AT + Vector3(0, 0.17, 0))
		if hand.pinch_point().distance_to(knob) < LEVER_REACH:
			_lever_hand = hand
			_lever_start = along
			hand.busy = self
			hand.pulse()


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

## +y du volant sort vers le conducteur.
static func _wheel_basis() -> Basis:
	return Basis(Vector3.RIGHT, deg_to_rad(WHEEL_TILT))


func _on_wheel(at: Vector3) -> Vector3:
	return Transform3D(_wheel_basis(), WHEEL_AT).affine_inverse() * (car.global_transform.affine_inverse() * at)


func _angle_on_wheel(at: Vector3) -> float:
	var local: Vector3 = _on_wheel(at)
	return atan2(local.x, local.z)


func _build_cabin() -> void:
	_cabin = Node3D.new()
	_cabin.name = "Cabin"
	add_child(_cabin)
	_seat = Node3D.new()
	_wheel = Node3D.new()
	_lever = Node3D.new()
	_speed = Label3D.new()
	_leave = VrPushButton.create("DESCENDRE", Color(1.0, 0.7, 0.2), 0.024)
	_leave.pressed.connect(func() -> void: _send(InputActions.INTERACT))
	_cabin.add_child(PartModel.create("vr/cockpit", Color(0.42, 0.25, 0.85)))
	_wheel.add_child(PartModel.create("vr/steering_wheel"))
	_lever.add_child(PartModel.create("vr/drive_lever"))
	_lever.position = LEVER_AT
	_seat.position = EYES
	_seat.rotation.y = PI
	_leave.lay_label()
	_leave.position = Vector3(-0.03, 0.772, 0.345)
	_leave.rotation = Vector3(1.75, PI, 0)
	_speed.font = UiKit.FONT_BLACK
	_speed.font_size = 64
	_speed.pixel_size = 0.0007
	_speed.modulate = Color(0.4, 0.95, 1.0)
	_speed.position = Vector3(0.36, 0.925, 0.33)
	_speed.rotation = Vector3(-0.35, PI, 0)
	for part: Node3D in [_wheel, _lever, _seat, _leave, _speed]:
		_cabin.add_child(part)
