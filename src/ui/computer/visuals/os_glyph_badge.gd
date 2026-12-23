class_name OsGlyphBadge
extends Control
## Médaillon rond avec un pictogramme d'Overfit OS (`OsGlyphs`) ou, à défaut,
## un caractère : trophées, paliers, emplacements de sauvegarde…

var glyph: StringName = &""
var text: String = ""
var tint: Color = OsStyle.ACCENT
var lit: bool = true


## `glyph_id` : identifiant d'appli connu d'`OsGlyphs`, sinon `text` s'affiche.
static func create(glyph_id: StringName, color: Color, diameter: float = 46.0, glowing: bool = true,
		fallback_text: String = "?") -> OsGlyphBadge:
	var badge: OsGlyphBadge = OsGlyphBadge.new()
	badge.custom_minimum_size = Vector2(diameter, diameter)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.glyph = glyph_id
	badge.text = fallback_text
	badge.tint = color
	badge.lit = glowing
	return badge


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var center: Vector2 = Vector2(s, s) * 0.5
	var color: Color = tint if lit else tint.darkened(0.5)
	if lit:
		draw_circle(center, s * 0.5, Color(color, 0.25))
	draw_circle(center, s * 0.44, color.darkened(0.15))
	draw_circle(center - Vector2(0, s * 0.05), s * 0.38, color.lightened(0.08))
	draw_arc(center, s * 0.44, 0.0, TAU, 40, Color(1, 1, 1, 0.3 if lit else 0.12), 1.5, true)
	if glyph != &"":
		var inner: float = s * 0.7
		draw_set_transform(center - Vector2(inner, inner) * 0.5)
		OsGlyphs.draw(self, glyph, inner, color)
		draw_set_transform(Vector2.ZERO)
		if not lit:
			draw_circle(center, s * 0.44, Color(0.05, 0.05, 0.1, 0.45))
	else:
		var font_size: int = int(s * 0.42)
		var width: float = UiKit.FONT_BLACK.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(UiKit.FONT_BLACK, center + Vector2(-width * 0.5, font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT,
				-1, font_size, Color(1, 1, 1, 0.9 if lit else 0.4))
