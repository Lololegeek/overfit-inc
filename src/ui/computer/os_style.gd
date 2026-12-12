class_name OsStyle
extends RefCounted
## Charte graphique d'Overfit OS : couleurs, panneaux et fabriques de contrôles.
## Sobre et dense, façon console d'hébergeur : fonds sombres, bordures fines.

const TEXT: Color = Color(0.94, 0.95, 0.97)
const TEXT_MUTED: Color = Color(0.62, 0.66, 0.74)
const TEXT_FAINT: Color = Color(0.45, 0.49, 0.57)
const ACCENT: Color = Color(0.48, 0.66, 1.0)
const SUCCESS: Color = Color(0.45, 0.82, 0.55)
const DANGER: Color = Color(0.95, 0.45, 0.4)
const WARNING: Color = Color(0.95, 0.75, 0.35)
const SURFACE: Color = Color(1, 1, 1, 0.035)
const BORDER: Color = Color(1, 1, 1, 0.08)

const SIZE_TITLE: int = 20
const SIZE_BODY: int = 15
const SIZE_SMALL: int = 13


static func panel(fill: Color = SURFACE, border: Color = BORDER, padding: int = 14) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(padding)
	return box


static func card() -> PanelContainer:
	var container: PanelContainer = PanelContainer.new()
	container.add_theme_stylebox_override("panel", panel())
	return container


static func label(text: String, size: int = SIZE_BODY, color: Color = TEXT, wrap: bool = false) -> Label:
	var result: Label = Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	if wrap:
		result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


## Bouton sans focus clavier : Espace reste le raccourci de pause du temps.
static func button(text: String, primary: bool = false) -> Button:
	var result: Button = Button.new()
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override("font_size", SIZE_SMALL)
	var fill: Color = Color(ACCENT, 0.9) if primary else Color(1, 1, 1, 0.06)
	var text_color: Color = Color(0.05, 0.07, 0.1) if primary else TEXT
	result.add_theme_color_override("font_color", text_color)
	result.add_theme_color_override("font_hover_color", text_color)
	result.add_theme_color_override("font_pressed_color", text_color)
	result.add_theme_stylebox_override("normal", panel(fill, Color(1, 1, 1, 0.1), 8))
	result.add_theme_stylebox_override("hover", panel(fill.lightened(0.12), Color(1, 1, 1, 0.18), 8))
	result.add_theme_stylebox_override("pressed", panel(fill.darkened(0.12), Color(1, 1, 1, 0.18), 8))
	result.add_theme_stylebox_override("disabled", panel(Color(1, 1, 1, 0.03), BORDER, 8))
	return result


static func option_button() -> OptionButton:
	var result: OptionButton = OptionButton.new()
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override("font_size", SIZE_SMALL)
	result.add_theme_stylebox_override("normal", panel(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.1), 8))
	result.add_theme_stylebox_override("hover", panel(Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.18), 8))
	result.add_theme_stylebox_override("pressed", panel(Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.18), 8))
	return result


static func row(separation: int = 10) -> HBoxContainer:
	var result: HBoxContainer = HBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	return result


static func column(separation: int = 8) -> VBoxContainer:
	var result: VBoxContainer = VBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	return result


static func spacer() -> Control:
	var result: Control = Control.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return result


static func clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()
