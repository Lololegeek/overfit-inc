class_name OsStyle
extends RefCounted
## Charte graphique d'Overfit OS : couleurs, panneaux et fabriques de contrôles.
## Direction « néon de nuit » : fonds nuit violette en verre fumé, grandes
## en-têtes en dégradé aux couleurs de chaque appli, coins bien arrondis,
## boutons qui brillent, pastilles cliquables bien visibles au doigt.

const TEXT: Color = Color(0.94, 0.95, 0.97)
const TEXT_MUTED: Color = Color(0.62, 0.66, 0.74)
const TEXT_FAINT: Color = Color(0.45, 0.49, 0.57)
const ACCENT: Color = Color(0.6, 0.55, 1.0)
const SUCCESS: Color = Color(0.45, 0.82, 0.55)
const DANGER: Color = Color(0.95, 0.45, 0.4)
const WARNING: Color = Color(0.95, 0.75, 0.35)
const SURFACE: Color = Color(0.8, 0.75, 1.0, 0.045)
const BORDER: Color = Color(1, 1, 1, 0.08)
const WINDOW_FILL: Color = Color(0.05, 0.045, 0.095, 0.97)
const BAR_FILL: Color = Color(0.035, 0.03, 0.075, 0.94)
const INK: Color = Color(0.05, 0.07, 0.1)

const SIZE_HERO: int = 34
const SIZE_TITLE: int = 23
const SIZE_BODY: int = 17
const SIZE_SMALL: int = 15
const SIZE_TINY: int = 12
const RADIUS: int = 12


static func panel(fill: Color = SURFACE, border: Color = BORDER, padding: int = 14) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(RADIUS)
	box.set_content_margin_all(padding)
	box.anti_aliasing = true
	return box


## Cadre d'une fenêtre d'application. La fenêtre au premier plan a une bordure
## bleutée et une ombre plus marquée.
static func window_panel(active: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = panel(WINDOW_FILL, Color(ACCENT, 0.6) if active else Color(1, 1, 1, 0.12), 0)
	box.set_corner_radius_all(16)
	box.shadow_color = Color(0.25, 0.15, 0.6, 0.45) if active else Color(0, 0, 0, 0.3)
	box.shadow_size = 28 if active else 10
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
## Le bouton principal brille de la couleur d'accent ; les autres sont en verre.
static func button(text: String, primary: bool = false, color: Color = ACCENT) -> Button:
	var result: Button = Button.new()
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override("font_size", SIZE_SMALL)
	result.add_theme_font_override("font", UiKit.FONT_BOLD)
	var fill: Color = color if primary else Color(1, 1, 1, 0.07)
	var edge: Color = Color(color.lightened(0.35), 0.7) if primary else Color(1, 1, 1, 0.16)
	var text_color: Color = INK if primary else TEXT
	result.add_theme_color_override("font_color", text_color)
	result.add_theme_color_override("font_hover_color", text_color)
	result.add_theme_color_override("font_pressed_color", text_color)
	result.add_theme_color_override("font_disabled_color", TEXT_FAINT)
	result.add_theme_stylebox_override("normal", _button_box(fill, edge, primary, color))
	result.add_theme_stylebox_override("hover", _button_box(fill.lightened(0.14), edge.lightened(0.2), primary, color))
	result.add_theme_stylebox_override("pressed", _button_box(fill.darkened(0.15), edge, primary, color))
	result.add_theme_stylebox_override("disabled", _button_box(Color(1, 1, 1, 0.03), BORDER, false, color))
	result.custom_minimum_size.y = 38
	return result


static func _button_box(fill: Color, edge: Color, glow: bool, color: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = panel(fill, edge, 0)
	box.set_corner_radius_all(10)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	if glow:
		box.shadow_color = Color(color, 0.35)
		box.shadow_size = 8
	return box


## Pastille à cocher (talents, options, outils) : bien visible éteinte,
## pleine et cochée allumée. `on_toggle(on)` est appelé au clic.
static func chip(text: String, selected: bool, color: Color = ACCENT) -> Button:
	var result: Button = Button.new()
	result.text = ("✓  " if selected else "+  ") + text
	result.toggle_mode = true
	result.button_pressed = selected
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override("font_size", SIZE_SMALL)
	result.add_theme_font_override("font", UiKit.FONT_BOLD)
	result.custom_minimum_size.y = 40
	var off: StyleBoxFlat = _chip_box(Color(1, 1, 1, 0.05), Color(color, 0.55))
	var on: StyleBoxFlat = _chip_box(Color(color, 0.92), color.lightened(0.3))
	on.shadow_color = Color(color, 0.35)
	on.shadow_size = 6
	result.add_theme_stylebox_override("normal", on if selected else off)
	result.add_theme_stylebox_override("pressed", on)
	result.add_theme_stylebox_override("hover", _chip_box(Color(color, 0.18), color.lightened(0.2)))
	result.add_theme_stylebox_override("hover_pressed", on)
	var text_color: Color = INK if selected else color.lightened(0.45)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(key, INK if key.contains("pressed") else text_color)
	return result


static func _chip_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = panel(fill, edge, 0)
	box.set_corner_radius_all(20)
	box.set_border_width_all(2)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


static func option_button() -> OptionButton:
	var result: OptionButton = OptionButton.new()
	result.focus_mode = Control.FOCUS_NONE
	result.add_theme_font_size_override("font_size", SIZE_SMALL)
	result.custom_minimum_size.y = 38
	result.add_theme_stylebox_override("normal", _button_box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.14), false, ACCENT))
	result.add_theme_stylebox_override("hover", _button_box(Color(1, 1, 1, 0.1), Color(ACCENT, 0.6), false, ACCENT))
	result.add_theme_stylebox_override("pressed", _button_box(Color(1, 1, 1, 0.1), Color(ACCENT, 0.6), false, ACCENT))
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


## Bandeau d'en-tête d'une application, aux couleurs de son icône : un fond
## en dégradé avec des halos, la grande icône de l'appli, le titre, le
## sous-titre et, dessous, des chiffres clés (`stat_tile`).
static func hero(title: String, subtitle: String, color: Color, tiles: Array[Control] = [], app: OsApp = null) -> PanelContainer:
	var container: PanelContainer = PanelContainer.new()
	container.name = "Hero"
	container.clip_contents = true
	var box: StyleBoxFlat = panel(Color(color.darkened(0.55), 0.85), Color(color, 0.55), 0)
	box.set_corner_radius_all(18)
	box.shadow_color = Color(color, 0.18)
	box.shadow_size = 14
	container.add_theme_stylebox_override("panel", box)
	container.add_child(HeroGlow.create(color))
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 22)
	container.add_child(margin)
	var rows: VBoxContainer = column(14)
	margin.add_child(rows)
	var top: HBoxContainer = row(18)
	rows.add_child(top)
	if app != null:
		var icon_box: CenterContainer = CenterContainer.new()
		icon_box.add_child(OsIcon.create(app, 76))
		top.add_child(icon_box)
	var texts: VBoxContainer = column(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	var heading: Label = label(title, SIZE_HERO, TEXT)
	heading.add_theme_font_override("font", UiKit.FONT_BLACK)
	heading.add_theme_color_override("font_shadow_color", Color(color.darkened(0.6), 0.8))
	heading.add_theme_constant_override("shadow_offset_y", 2)
	texts.add_child(heading)
	texts.add_child(label(subtitle, SIZE_SMALL, color.lightened(0.55), true))
	top.add_child(texts)
	if not tiles.is_empty():
		# Les tuiles passent à la ligne sur un écran étroit (téléphone).
		var flow: HFlowContainer = HFlowContainer.new()
		flow.name = "Tiles"
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 12)
		for tile: Control in tiles:
			flow.add_child(tile)
		rows.add_child(flow)
	return container


## Bandeau d'en-tête aux couleurs d'une application d'Overfit OS.
static func app_hero(app_id: StringName, subtitle: String, tiles: Array[Control] = []) -> PanelContainer:
	var app: OsApp = OsApps.find(app_id)
	return hero(app.title if app != null else String(app_id), subtitle, app.icon_color if app != null else ACCENT, tiles, app)


## Tuile « chiffre clé » : une valeur en gros, sa légende dessous, un trait
## de couleur en haut.
static func stat_tile(caption: String, value: String, color: Color = TEXT) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.custom_minimum_size = Vector2(150, 0)
	var box: StyleBoxFlat = panel(Color(0.02, 0.01, 0.06, 0.55), Color(1, 1, 1, 0.1), 12)
	box.border_width_top = 3
	box.border_color = Color(color, 0.85) if color != TEXT else Color(1, 1, 1, 0.25)
	box.content_margin_left = 14
	box.content_margin_right = 14
	tile.add_theme_stylebox_override("panel", box)
	var rows: VBoxContainer = column(0)
	tile.add_child(rows)
	var number: Label = label(value, SIZE_TITLE + 3, color)
	number.add_theme_font_override("font", UiKit.FONT_BLACK)
	number.name = "Value"
	rows.add_child(number)
	rows.add_child(label(caption.to_upper(), SIZE_TINY, TEXT_MUTED))
	return tile


## Titre de section dans une page, en petites capitales, avec un trait.
static func section(text: String) -> Label:
	var result: Label = label(text.to_upper(), SIZE_TINY + 1, Color(ACCENT.lightened(0.35), 0.95))
	result.add_theme_font_override("font", UiKit.FONT_BOLD)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(ACCENT, 0.25)
	box.border_width_bottom = 1
	box.content_margin_top = 10
	box.content_margin_bottom = 6
	result.add_theme_stylebox_override("normal", box)
	return result


## Carte teintée (accent à gauche) pour faire ressortir un élément.
static func accent_card(color: Color) -> PanelContainer:
	var container: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = panel(Color(color, 0.08), Color(color, 0.32), 16)
	box.set_corner_radius_all(14)
	box.border_width_left = 4
	box.shadow_color = Color(0, 0, 0, 0.25)
	box.shadow_size = 6
	box.shadow_offset = Vector2(0, 2)
	container.add_theme_stylebox_override("panel", box)
	return container
