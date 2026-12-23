class_name WeekStrip
extends Control
## Frise horizontale de jours (le défi de la semaine) : jours passés cochés,
## aujourd'hui allumé, jours à venir en petits points, reliés par un trait.

const DOT_GAP: float = 24.0

var days: int = 7
var elapsed: int = 0
var color: Color = OsStyle.WARNING


static func create(day_count: int, days_elapsed: int, tint: Color) -> WeekStrip:
	var strip: WeekStrip = WeekStrip.new()
	strip.days = day_count
	strip.elapsed = days_elapsed
	strip.color = tint
	strip.custom_minimum_size = Vector2(DOT_GAP * day_count, 24)
	strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return strip


func _draw() -> void:
	var y: float = size.y * 0.5
	var first: Vector2 = Vector2(DOT_GAP * 0.5, y)
	var last: Vector2 = Vector2(DOT_GAP * (days - 0.5), y)
	draw_line(first, last, Color(1, 1, 1, 0.12), 2.0)
	if elapsed > 0:
		draw_line(first, Vector2(DOT_GAP * (mini(elapsed, days - 1) + 0.5), y), Color(color, 0.6), 2.0)
	for i: int in days:
		var center: Vector2 = Vector2(DOT_GAP * (i + 0.5), y)
		if i < elapsed:
			draw_circle(center, 7.0, color)
			draw_polyline(PackedVector2Array([center + Vector2(-3.2, 0), center + Vector2(-0.8, 2.6), center + Vector2(3.6, -2.6)]),
					OsStyle.INK, 2.0, true)
		elif i == elapsed:
			draw_circle(center, 11.0, Color(color, 0.22))
			draw_circle(center, 7.0, color)
			draw_circle(center, 2.8, Color(1, 1, 1))
		else:
			draw_circle(center, 4.5, Color(1, 1, 1, 0.2))
