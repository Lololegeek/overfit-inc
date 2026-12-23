class_name OsSelect
extends RefCounted
## Habillage des listes déroulantes (`OptionButton`) d'Overfit OS et des menus :
## un bouton en verre avec un chevron dessiné, et un menu ouvert sombre aux
## coins arrondis, des lignes hautes (plus encore au doigt), le survol en
## violet et une coche sur l'élément choisi. Les icônes sont dessinées une
## fois au premier usage, sans fichier image.

const ROW_GAP_MOUSE: int = 12
const ROW_GAP_TOUCH: int = 22
const POPUP_MAX_HEIGHT: int = 560

static var _chevron: ImageTexture
static var _check: ImageTexture
static var _blank: ImageTexture


## Applique le style au bouton et à son menu.
static func style(button: OptionButton, color: Color = OsStyle.ACCENT) -> void:
	button.add_theme_stylebox_override("normal", _field_box(Color(0.1, 0.09, 0.18, 0.95), Color(1, 1, 1, 0.14)))
	button.add_theme_stylebox_override("hover", _field_box(Color(0.13, 0.11, 0.24, 0.98), Color(color, 0.75)))
	button.add_theme_stylebox_override("pressed", _field_box(Color(color, 0.22), color))
	button.add_theme_stylebox_override("hover_pressed", _field_box(Color(color, 0.22), color))
	button.add_theme_stylebox_override("disabled", _field_box(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, OsStyle.TEXT)
	button.add_theme_color_override("font_disabled_color", OsStyle.TEXT_FAINT)
	button.add_theme_icon_override("arrow", chevron())
	button.add_theme_constant_override("arrow_margin", 14)
	button.add_theme_constant_override("modulate_arrow", 1)
	style_popup(button.get_popup(), color)


## Menu ouvert : le même habillage sert à tout `PopupMenu` du jeu.
static func style_popup(popup: PopupMenu, color: Color = OsStyle.ACCENT) -> void:
	popup.transparent_bg = true
	popup.transparent = true
	popup.max_size = Vector2i(16384, POPUP_MAX_HEIGHT)
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = Color(0.07, 0.06, 0.13, 0.98)
	panel.border_color = Color(color, 0.55)
	panel.set_border_width_all(1)
	panel.border_width_top = 2
	panel.set_corner_radius_all(14)
	panel.set_content_margin_all(8)
	panel.anti_aliasing = true
	popup.add_theme_stylebox_override("panel", panel)
	var hover: StyleBoxFlat = StyleBoxFlat.new()
	hover.bg_color = Color(color, 0.32)
	hover.border_color = Color(color, 0.8)
	hover.border_width_left = 3
	hover.set_corner_radius_all(9)
	hover.anti_aliasing = true
	popup.add_theme_stylebox_override("hover", hover)
	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = Color(1, 1, 1, 0.08)
	line.thickness = 1
	popup.add_theme_stylebox_override("separator", line)
	popup.add_theme_font_size_override("font_size", OsStyle.SIZE_BODY)
	popup.add_theme_color_override("font_color", OsStyle.TEXT.darkened(0.08))
	popup.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	popup.add_theme_color_override("font_disabled_color", OsStyle.TEXT_FAINT)
	popup.add_theme_constant_override("v_separation", ROW_GAP_TOUCH if TouchInput.is_enabled() else ROW_GAP_MOUSE)
	popup.add_theme_constant_override("h_separation", 10)
	popup.add_theme_constant_override("item_start_padding", 10)
	popup.add_theme_constant_override("item_end_padding", 14)
	for key: String in ["radio_checked", "checked"]:
		popup.add_theme_icon_override(key, check())
	for key: String in ["radio_unchecked", "unchecked", "radio_checked_disabled", "radio_unchecked_disabled"]:
		popup.add_theme_icon_override(key, blank())


static func _field_box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	box.content_margin_left = 14
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	box.anti_aliasing = true
	return box


## Chevron vers le bas, violet clair.
static func chevron() -> ImageTexture:
	if _chevron == null:
		_chevron = _draw_icon(18, [Vector2(0.2, 0.38), Vector2(0.5, 0.66), Vector2(0.8, 0.38)], OsStyle.ACCENT.lightened(0.35), 0.13)
	return _chevron


## Coche de l'élément choisi.
static func check() -> ImageTexture:
	if _check == null:
		_check = _draw_icon(20, [Vector2(0.18, 0.52), Vector2(0.42, 0.75), Vector2(0.84, 0.28)], OsStyle.SUCCESS.lightened(0.15), 0.14)
	return _check


## Icône vide de la taille de la coche : les textes restent alignés.
static func blank() -> ImageTexture:
	if _blank == null:
		var image: Image = Image.create(20, 20, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		_blank = ImageTexture.create_from_image(image)
	return _blank


## Trait épais à bouts ronds le long de `points` (coordonnées de 0 à 1),
## dessiné en grand puis réduit pour des bords lisses.
static func _draw_icon(pixels: int, points: Array[Vector2], color: Color, width: float) -> ImageTexture:
	var scale: int = 4
	var big: int = pixels * scale
	var image: Image = Image.create(big, big, false, Image.FORMAT_RGBA8)
	image.fill(Color(color, 0.0))
	var radius: float = width * big * 0.5
	for x: int in big:
		for y: int in big:
			var p: Vector2 = Vector2(x + 0.5, y + 0.5)
			for i: int in points.size() - 1:
				var a: Vector2 = points[i] * big
				var b: Vector2 = points[i + 1] * big
				var t: float = clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
				if p.distance_to(a + (b - a) * t) <= radius:
					image.set_pixel(x, y, color)
					break
	image.resize(pixels, pixels, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)
