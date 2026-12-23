class_name OsRing
extends Control
## Anneau de progression : un arc lumineux de 0 à `ratio`, une valeur au
## centre et une légende dessous.

var ratio: float = 0.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()
var center_text: String = ""
var caption: String = ""
var color: Color = OsStyle.ACCENT


static func create(value: float, text: String, caption_text: String = "", tint: Color = OsStyle.ACCENT,
		diameter: float = 120.0) -> OsRing:
	var ring: OsRing = OsRing.new()
	ring.custom_minimum_size = Vector2(diameter, diameter + (20.0 if not caption_text.is_empty() else 0.0))
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.ratio = value
	ring.center_text = text
	ring.caption = caption_text
	ring.color = tint
	return ring


func _draw() -> void:
	var diameter: float = minf(size.x, size.y - (20.0 if not caption.is_empty() else 0.0))
	var radius: float = diameter * 0.5 - 8.0
	var center: Vector2 = Vector2(size.x * 0.5, diameter * 0.5)
	var width: float = maxf(8.0, diameter * 0.09)
	draw_arc(center, radius, 0.0, TAU, 72, Color(1, 1, 1, 0.08), width, true)
	if ratio > 0.0:
		var start: float = -PI * 0.5
		var end: float = start + TAU * ratio
		draw_arc(center, radius, start, end, 72, Color(color, 0.25), width + 8.0, true)
		draw_arc(center, radius, start, end, 72, color, width, true)
		draw_circle(center + Vector2(cos(end), sin(end)) * radius, width * 0.5, color.lightened(0.4))
	var font: Font = UiKit.FONT_BLACK
	var font_size: int = int(diameter * 0.22)
	var text_width: float = font.get_string_size(center_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-text_width * 0.5, font_size * 0.36), center_text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, font_size, OsStyle.TEXT)
	if not caption.is_empty():
		var small: int = OsStyle.SIZE_TINY
		var caption_width: float = UiKit.FONT_BOLD.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		draw_string(UiKit.FONT_BOLD, Vector2(size.x * 0.5 - caption_width * 0.5, size.y - 4.0), caption,
				HORIZONTAL_ALIGNMENT_LEFT, -1, small, OsStyle.TEXT_MUTED)
