class_name OsNotifier
extends PanelContainer
## Bulle de notification en bas à droite du bureau, au-dessus de la zone de
## notification : messages des applications et bilans de journée.

const SECONDS: float = 4.5
const WIDTH: float = 420.0

var _label: Label
var _tween: Tween


func _init() -> void:
	name = "Notifier"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, 0)
	modulate.a = 0.0
	var box: StyleBoxFlat = OsStyle.panel(OsStyle.WINDOW_FILL, Color(1, 1, 1, 0.14), 14)
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 12
	add_theme_stylebox_override("panel", box)
	_label = OsStyle.label("", OsStyle.SIZE_SMALL, OsStyle.TEXT, true)
	_label.name = "Text"
	add_child(_label)


func notify(text: String, is_error: bool = false) -> void:
	_label.text = text
	_label.add_theme_color_override("font_color", OsStyle.DANGER if is_error else OsStyle.TEXT)
	add_theme_stylebox_override("panel", _style(is_error))
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_interval(SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)


func text() -> String:
	return _label.text


func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_label.text = ""


func _style(is_error: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = OsStyle.panel(OsStyle.WINDOW_FILL, Color(OsStyle.DANGER, 0.6) if is_error else Color(OsStyle.SUCCESS, 0.45), 14)
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 12
	return box
