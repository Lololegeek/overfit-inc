class_name TouchJoystick
extends Control
## Joystick virtuel pour se déplacer : le doigt posé dans la zone devient le
## centre, la distance donne la vitesse, et le pousser au bord fait courir.

const RADIUS: float = 110.0
const DEAD_ZONE: float = 0.12
const SPRINT_THRESHOLD: float = 0.95

var _finger: int = -1
var _origin: Vector2 = Vector2.ZERO
var _vector: Vector2 = Vector2.ZERO


func _init() -> void:
	name = "Joystick"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Direction et intensité (longueur de 0 à 1), x vers la droite, y vers le bas.
func vector() -> Vector2:
	return _vector


## Place le doigt virtuellement (utile aux tests) : `offset` depuis le centre.
func hold(offset: Vector2) -> void:
	_origin = get_global_rect().get_center()
	_finger = 99
	_update(_origin + offset)


func release() -> void:
	_finger = -1
	_vector = Vector2.ZERO
	_apply()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _finger < 0 and get_global_rect().has_point(touch.position):
			_finger = touch.index
			_origin = touch.position
			_update(touch.position)
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _finger:
			release()
			get_viewport().set_input_as_handled()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _finger:
		_update(drag.position)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _finger >= 0:
		release()


func _update(point: Vector2) -> void:
	var offset: Vector2 = (point - _origin).limit_length(RADIUS) / RADIUS
	_vector = offset if offset.length() >= DEAD_ZONE else Vector2.ZERO
	_apply()
	queue_redraw()


func _apply() -> void:
	_set_axis(InputActions.MOVE_LEFT, maxf(0.0, -_vector.x))
	_set_axis(InputActions.MOVE_RIGHT, maxf(0.0, _vector.x))
	_set_axis(InputActions.MOVE_FORWARD, maxf(0.0, -_vector.y))
	_set_axis(InputActions.MOVE_BACK, maxf(0.0, _vector.y))
	if _vector.length() >= SPRINT_THRESHOLD:
		Input.action_press(InputActions.SPRINT)
	else:
		Input.action_release(InputActions.SPRINT)


static func _set_axis(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _draw() -> void:
	var center: Vector2 = (_origin - global_position) if _finger >= 0 else size * 0.5
	draw_circle(center, RADIUS, Color(0.06, 0.07, 0.09, 0.35))
	draw_arc(center, RADIUS, 0.0, TAU, 64, Color(1, 1, 1, 0.25), 2.0, true)
	draw_circle(center + _vector * RADIUS, RADIUS * 0.38, Color(1, 1, 1, 0.45 if _finger >= 0 else 0.25))
