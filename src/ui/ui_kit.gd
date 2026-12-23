class_name UiKit
extends RefCounted
## Charte des écrans de jeu (HUD, écran titre, menus) : verre fumé, dégradé
## violet-cyan du logo, typo Inter. Les applis du PC gardent OsStyle.

const VIOLET: Color = Color(0.43, 0.27, 0.98)
const CYAN: Color = Color(0.16, 0.84, 0.95)
const PINK: Color = Color(1.0, 0.36, 0.54)
const GOLD: Color = Color(1.0, 0.84, 0.4)
const MINT: Color = Color(0.4, 0.92, 0.66)
const TEXT: Color = Color(0.96, 0.96, 1.0)
const TEXT_MUTED: Color = Color(0.7, 0.72, 0.84)
const TEXT_FAINT: Color = Color(0.5, 0.52, 0.66)
const GLASS: Color = Color(0.07, 0.06, 0.14, 0.72)
const GLASS_EDGE: Color = Color(1, 1, 1, 0.1)
const DEEP: Color = Color(0.035, 0.03, 0.08)

const FONT_BOLD: FontFile = preload("res://assets/fonts/Inter-Bold.otf")
const FONT_BLACK: FontFile = preload("res://assets/fonts/InterDisplay-Black.otf")
const LOGO_WORDMARK: Texture2D = preload("res://assets/branding/logo_wordmark.png")
const LOGO_EMBLEM: Texture2D = preload("res://assets/branding/logo_emblem.png")

const HOVER_SCALE: float = 1.03


## Panneau de verre fumé : fond sombre translucide, liseré clair, ombre douce.
static func glass(radius: int = 14, padding: int = 14, fill: Color = GLASS, edge: Color = GLASS_EDGE) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.shadow_color = Color(0.1, 0.04, 0.3, 0.45)
	box.shadow_size = 16
	box.shadow_offset = Vector2(0, 5)
	if edge == GLASS_EDGE:
		# Liseré du haut un peu lumineux, aux couleurs du logo.
		box.border_color = Color(0.6, 0.55, 1.0, 0.22)
		box.border_width_top = 2
	box.anti_aliasing = true
	return box


static func glass_panel(radius: int = 14, padding: int = 14) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", glass(radius, padding))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


static func label(text: String, size: int, color: Color = TEXT, font: Font = null) -> Label:
	var result: Label = Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	if font != null:
		result.add_theme_font_override("font", font)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


## Pastille arrondie (palier, badge, touche).
static func pill(text: String, color: Color, size: int = 12) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = glass(999, 0, Color(color, 0.18), Color(color, 0.55))
	box.shadow_size = 0
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text_label: Label = label(text, size, color.lightened(0.35), FONT_BOLD)
	text_label.name = "Text"
	panel.add_child(text_label)
	return panel


## Touche de clavier dessinée (aide des commandes, invite d'interaction).
static func keycap(key: String, size: int = 13) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = glass(6, 0, Color(0.94, 0.94, 1.0, 0.95), Color(1, 1, 1, 1))
	box.border_width_bottom = 3
	box.border_color = Color(0.62, 0.62, 0.78)
	box.shadow_size = 0
	box.content_margin_left = 7
	box.content_margin_right = 7
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label(key, size, DEEP, FONT_BOLD))
	return panel


## Grand bouton de menu. Le principal porte la couleur du logo et une lueur ;
## les autres sont en verre. Survol : légère mise à l'échelle.
static func menu_button(text: String, primary: bool = false, height: int = 52) -> Button:
	var button: Button = Button.new()
	button.text = text
	style_button(button, primary, height)
	return button


## Applique le style des grands boutons de menu à un bouton existant.
static func style_button(button: Button, primary: bool = false, height: int = 52) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(button.custom_minimum_size.x, height)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_override("font", FONT_BOLD)
	button.add_theme_font_size_override("font_size", 17)
	var fill: Color = VIOLET if primary else Color(1, 1, 1, 0.06)
	var edge: Color = Color(0.75, 0.68, 1.0, 0.9) if primary else Color(1, 1, 1, 0.14)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, TEXT)
	button.add_theme_color_override("font_disabled_color", TEXT_FAINT)
	var normal: StyleBoxFlat = glass(12, 12, fill, edge)
	var hover: StyleBoxFlat = glass(12, 12, fill.lightened(0.14) if primary else Color(1, 1, 1, 0.12), edge.lightened(0.2))
	var pressed: StyleBoxFlat = glass(12, 12, fill.darkened(0.15) if primary else Color(1, 1, 1, 0.04), edge)
	var disabled: StyleBoxFlat = glass(12, 12, Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.06))
	if primary:
		for box: StyleBoxFlat in [normal, hover, pressed]:
			box.shadow_color = Color(VIOLET, 0.55)
			box.shadow_size = 18
			box.shadow_offset = Vector2.ZERO
		hover.shadow_size = 26
	disabled.shadow_size = 0
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_hover_bounce(button)


## Voile plein écran derrière un menu : nuit violette translucide.
static func dim(alpha: float = 0.82) -> ColorRect:
	var shade: ColorRect = ColorRect.new()
	shade.name = "Dim"
	shade.color = Color(0.04, 0.025, 0.1, alpha)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return shade


## Le contrôle grossit un peu au survol, depuis son centre.
static func add_hover_bounce(control: Control) -> void:
	control.resized.connect(func() -> void: control.pivot_offset = control.size * 0.5)
	control.mouse_entered.connect(func() -> void: _tween_scale(control, HOVER_SCALE))
	control.mouse_exited.connect(func() -> void: _tween_scale(control, 1.0))


static func _tween_scale(control: Control, target: float) -> void:
	if not control.is_inside_tree():
		return
	var tween: Tween = control.create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", Vector2(target, target), 0.16)


## Apparition en fondu avec un léger zoom. On n'anime pas la position : les
## conteneurs la recalculent.
static func reveal(control: Control, delay: float, from_scale: float = 0.96) -> void:
	if not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	control.modulate.a = 0.0
	control.scale = Vector2(from_scale, from_scale)
	var tween: Tween = control.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "modulate:a", 1.0, 0.45).set_delay(delay)
	tween.tween_property(control, "scale", Vector2.ONE, 0.55).set_delay(delay)


## Barre de progression fine aux couleurs du logo.
static func progress_bar(height: int = 6, fill_color: Color = CYAN) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.max_value = 1.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.08)
	back.set_corner_radius_all(height)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(height)
	fill.shadow_color = Color(fill_color, 0.5)
	fill.shadow_size = 4
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	return bar
