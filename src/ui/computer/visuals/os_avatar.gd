class_name OsAvatar
extends Control
## Pastille ronde avec les initiales d'une personne ou d'une entreprise, sur un
## dégradé dont la teinte vient du nom : le même expéditeur garde toujours la
## même couleur, d'une appli à l'autre.

var _initials: String = ""
var _color: Color = OsStyle.ACCENT


static func create(name_text: String, diameter: float = 44.0, color: Color = Color(0, 0, 0, 0)) -> OsAvatar:
	var avatar: OsAvatar = OsAvatar.new()
	avatar.custom_minimum_size = Vector2(diameter, diameter)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar._initials = initials_of(name_text)
	avatar._color = color if color.a > 0.0 else tint_of(name_text)
	return avatar


## Deux lettres au plus : la première de chacun des deux premiers mots.
static func initials_of(name_text: String) -> String:
	var words: PackedStringArray = []
	for word: String in name_text.replace("«", " ").replace("»", " ").replace("-", " ").split(" ", false):
		var first: String = word.left(1)
		if first.to_upper() != first.to_lower() or first.is_valid_int():
			words.append(first.to_upper())
		if words.size() == 2:
			break
	return "".join(words) if not words.is_empty() else "?"


## Teinte stable tirée du nom.
static func tint_of(name_text: String) -> Color:
	var hue: float = float(absi(name_text.hash()) % 360) / 360.0
	return Color.from_hsv(hue, 0.55, 0.92)


func _draw() -> void:
	var radius: float = minf(size.x, size.y) * 0.5
	var center: Vector2 = size * 0.5
	draw_circle(center + Vector2(0, 2), radius, Color(0, 0, 0, 0.3))
	# Dégradé vertical par anneaux : clair en haut, plus sombre en bas.
	var steps: int = 10
	for i: int in steps:
		var t: float = float(i) / float(steps - 1)
		var shade: Color = _color.lightened(0.2).lerp(_color.darkened(0.35), t)
		draw_circle(center + Vector2(0, t * radius * 0.12), radius * (1.0 - t * 0.12), shade)
	draw_arc(center, radius - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 1.5, true)
	var font: Font = UiKit.FONT_BLACK
	var font_size: int = int(radius * 0.8)
	var text_size: Vector2 = font.get_string_size(_initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline: Vector2 = center + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) * 0.5 - font.get_descent(font_size) * 0.3)
	draw_string(font, baseline + Vector2(0, 1), _initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.35))
	draw_string(font, baseline, _initials, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1))
