class_name OsStyle
extends RefCounted
## Charte graphique d'Overfit OS : couleurs, panneaux et fabriques de contrôles.
## Sobre et dense, façon console d'hébergeur : fonds nuit violette, bordures
## fines, accent lavande aux couleurs du logo.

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

const SIZE_HERO: int = 26
const SIZE_TITLE: int = 20
const SIZE_BODY: int = 15
const SIZE_SMALL: int = 13
const SIZE_TINY: int = 11


static func panel(fill: Color = SURFACE, border: Color = BORDER, padding: int = 14) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(padding)
	box.anti_aliasing = true
	return box


## Cadre d'une fenêtre d'application. La fenêtre au premier plan a une bordure
## bleutée et une ombre plus marquée.
static func window_panel(active: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = panel(WINDOW_FILL, Color(ACCENT, 0.55) if active else Color(1, 1, 1, 0.12), 0)
	box.shadow_color = Color(0, 0, 0, 0.45 if active else 0.25)
	box.shadow_size = 18 if active else 8
	return box


## Pastille colorée portant le sigle d'une application (icônes, barre de titre,
## barre des tâches, menu Démarrer).
static func app_badge(text: String, color: Color, side: float, font_size: int) -> PanelContainer:
	var badge: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = panel(color, Color(1, 1, 1, 0.18), 0)
	box.set_corner_radius_all(int(side * 0.22))
	badge.add_theme_stylebox_override("panel", box)
	badge.custom_minimum_size = Vector2(side, side)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph: Label = label(text, font_size, INK)
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(glyph)
	return badge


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
	result.add_theme_font_override("font", UiKit.FONT_BOLD)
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


## Bandeau d'en-tête d'une application, aux couleurs de son icône : titre,
## sous-titre et, à droite, des chiffres clés (`stat_tile`).
static func hero(title: String, subtitle: String, color: Color, tiles: Array[Control] = []) -> PanelContainer:
	var container: PanelContainer = PanelContainer.new()
	container.name = "Hero"
	var box: StyleBoxFlat = panel(Color(color, 0.12), Color(color, 0.4), 16)
	box.set_corner_radius_all(14)
	box.border_width_left = 4
	container.add_theme_stylebox_override("panel", box)
	var rows: VBoxContainer = column(10)
	container.add_child(rows)
	var texts: VBoxContainer = column(2)
	var heading: Label = label(title, SIZE_HERO, TEXT)
	heading.add_theme_font_override("font", UiKit.FONT_BLACK)
	texts.add_child(heading)
	texts.add_child(label(subtitle, SIZE_SMALL, Color(color, 1.0).lightened(0.35), true))
	rows.add_child(texts)
	if not tiles.is_empty():
		# Les tuiles passent à la ligne sur un écran étroit (téléphone).
		var flow: HFlowContainer = HFlowContainer.new()
		flow.name = "Tiles"
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		for tile: Control in tiles:
			flow.add_child(tile)
		rows.add_child(flow)
	return container


## Bandeau d'en-tête aux couleurs d'une application d'Overfit OS.
static func app_hero(app_id: StringName, subtitle: String, tiles: Array[Control] = []) -> PanelContainer:
	var app: OsApp = OsApps.find(app_id)
	return hero(app.title if app != null else String(app_id), subtitle, app.icon_color if app != null else ACCENT, tiles)


## Petite tuile « chiffre clé » : une valeur en gros, sa légende en petit.
static func stat_tile(caption: String, value: String, color: Color = TEXT) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.custom_minimum_size = Vector2(130, 0)
	tile.add_theme_stylebox_override("panel", panel(Color(0, 0, 0, 0.25), Color(1, 1, 1, 0.08), 10))
	var rows: VBoxContainer = column(0)
	tile.add_child(rows)
	var number: Label = label(value, SIZE_TITLE, color)
	number.add_theme_font_override("font", UiKit.FONT_BOLD)
	number.name = "Value"
	rows.add_child(number)
	rows.add_child(label(caption, SIZE_TINY, TEXT_MUTED))
	return tile


## Titre de section dans une page, en petites capitales espacées.
static func section(text: String) -> Label:
	var result: Label = label(text.to_upper(), SIZE_TINY, TEXT_FAINT)
	result.add_theme_font_override("font", UiKit.FONT_BOLD)
	return result


## Carte teintée (accent à gauche) pour faire ressortir un élément.
static func accent_card(color: Color) -> PanelContainer:
	var container: PanelContainer = PanelContainer.new()
	var box: StyleBoxFlat = panel(Color(color, 0.07), Color(color, 0.3), 14)
	box.border_width_left = 3
	container.add_theme_stylebox_override("panel", box)
	return container
