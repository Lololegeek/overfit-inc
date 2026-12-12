class_name TouchActionButton
extends Control
## Bouton rond pour le pouce. Il réagit à n'importe quel doigt, même quand un
## autre tient déjà le joystick, et peut envoyer une action du jeu.

signal tapped

const RADIUS: float = 52.0

## Action envoyée au toucher (vide : seulement le signal `tapped`).
var action: StringName = &""
var caption: String = ""
var _finger: int = -1


static func build(label_text: String, game_action: StringName = &"", radius: float = RADIUS) -> TouchActionButton:
	var button: TouchActionButton = TouchActionButton.new()
	button.caption = label_text
	button.action = game_action
	button.custom_minimum_size = Vector2(radius, radius) * 2.0
	button.size = button.custom_minimum_size
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


func is_held() -> bool:
	return _finger >= 0


## Appui complet, comme un doigt posé puis levé (utile aux tests).
func tap() -> void:
	_press()
	_release()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed and _finger < 0 and _contains(touch.position):
		_finger = touch.index
		_press()
		get_viewport().set_input_as_handled()
	elif not touch.pressed and touch.index == _finger:
		_release()
		get_viewport().set_input_as_handled()


func _press() -> void:
	if action != &"":
		TouchInput.send_action(action, true)
	tapped.emit()
	queue_redraw()


func _release() -> void:
	_finger = -1
	if action != &"":
		TouchInput.send_action(action, false)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _finger >= 0:
		_release()


func _contains(point: Vector2) -> bool:
	var center: Vector2 = get_global_rect().get_center()
	return point.distance_to(center) <= size.x * 0.5


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var radius: float = size.x * 0.5
	draw_circle(center, radius, Color(0.06, 0.07, 0.09, 0.55 if _finger < 0 else 0.8))
	draw_arc(center, radius - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = 28 if caption.length() <= 2 else 18
	var text_size: Vector2 = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_string(font, center + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) * 0.35),
			caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.9))
