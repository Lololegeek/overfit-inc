class_name MeterBar
extends Control
## Barre de jauge seule, arrondie, avec un reflet lumineux sur la partie pleine.

var ratio: float = 0.0
var color: Color = OsStyle.ACCENT


static func create(value: float, tint: Color, height: float = 12.0) -> MeterBar:
	var bar: MeterBar = MeterBar.new()
	bar.custom_minimum_size = Vector2(60, height)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.ratio = clampf(value, 0.0, 1.0)
	bar.color = tint
	return bar


func _draw() -> void:
	var radius: float = size.y * 0.5
	_capsule(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.07))
	if ratio <= 0.0:
		return
	var width: float = maxf(size.y, size.x * ratio)
	_capsule(Rect2(Vector2(0, -2), Vector2(width, size.y + 4)), Color(color, 0.22))
	_capsule(Rect2(Vector2.ZERO, Vector2(width, size.y)), color)
	_capsule(Rect2(Vector2(radius * 0.5, 2), Vector2(maxf(0.0, width - radius), size.y * 0.3)), Color(1, 1, 1, 0.25))


func _capsule(rect: Rect2, tint: Color) -> void:
	var radius: float = rect.size.y * 0.5
	if rect.size.x <= rect.size.y:
		draw_circle(rect.get_center(), radius, tint)
		return
	draw_rect(Rect2(rect.position + Vector2(radius, 0), Vector2(rect.size.x - radius * 2.0, rect.size.y)), tint)
	draw_circle(rect.position + Vector2(radius, radius), radius, tint)
	draw_circle(rect.position + Vector2(rect.size.x - radius, radius), radius, tint)
