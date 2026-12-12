class_name TouchLookArea
extends Control
## Zone où glisser le doigt pour tourner la tête (moitié droite de l'écran,
## sous les boutons).

signal looked(relative: Vector2)

## Un doigt parcourt moins de distance qu'une souris : on amplifie un peu.
const SENSITIVITY: float = 1.6

var _finger: int = -1


func _init() -> void:
	name = "LookArea"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _finger < 0 and get_global_rect().has_point(touch.position):
			_finger = touch.index
		elif not touch.pressed and touch.index == _finger:
			_finger = -1
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _finger:
		looked.emit(drag.relative * SENSITIVITY)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_finger = -1
