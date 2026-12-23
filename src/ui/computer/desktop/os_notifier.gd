class_name OsNotifier
extends PanelContainer
## Bulle de notification en bas à droite du bureau, au-dessus de la zone de
## notification : messages des applications et bilans de journée.

const SECONDS: float = 4.5
const WIDTH: float = 420.0

var _label: Label
var _title: Label
## Message complet (le titre court est retiré du texte affiché).
var _text: String = ""
var _badge_slot: CenterContainer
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
	var line: HBoxContainer = OsStyle.row(12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)
	_badge_slot = CenterContainer.new()
	_badge_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_badge_slot)
	var texts: VBoxContainer = OsStyle.column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	_title = OsStyle.label("", OsStyle.SIZE_SMALL, OsStyle.ACCENT)
	_title.add_theme_font_override("font", UiKit.FONT_BOLD)
	texts.add_child(_title)
	_label = OsStyle.label("", OsStyle.SIZE_SMALL, OsStyle.TEXT, true)
	_label.name = "Text"
	texts.add_child(_label)


func notify(text: String, is_error: bool = false) -> void:
	_text = text
	_label.add_theme_color_override("font_color", OsStyle.DANGER.lightened(0.2) if is_error else OsStyle.TEXT)
	# Même famille de messages que les notifications du HUD : médaillon et titre.
	var kind: Array = HudToastCard.kind_of(text)
	var color: Color = OsStyle.DANGER if is_error else (kind[3] as Color)
	OsStyle.clear(_badge_slot)
	_badge_slot.add_child(OsGlyphBadge.create(kind[1], color, 40, true, "!" if is_error else str(kind[2])))
	var parts: PackedStringArray = HudToastCard.split(text)
	_title.text = parts[0] if not parts[0].is_empty() else ("Oups" if is_error else "Overfit OS")
	_label.text = parts[1]
	_title.add_theme_color_override("font_color", color.lightened(0.3))
	add_theme_stylebox_override("panel", _style(is_error, color))
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_interval(SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)


func text() -> String:
	return _text


func clear() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 0.0
	_text = ""
	_label.text = ""


func _style(is_error: bool, color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = OsStyle.panel(OsStyle.WINDOW_FILL, Color(OsStyle.DANGER, 0.6) if is_error else Color(color, 0.5), 14)
	box.set_corner_radius_all(16)
	box.border_width_left = 4
	box.shadow_color = Color(color, 0.25)
	box.shadow_size = 14
	return box
