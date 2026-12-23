class_name OsBars
extends Control
## Petit graphique en barres (ou en aire si `area`), sans axes : pour voir une
## tendance d'un coup d'œil. Les valeurs négatives descendent sous la ligne.

var values: PackedFloat32Array = PackedFloat32Array()
var labels: PackedStringArray = PackedStringArray()
var color: Color = OsStyle.ACCENT
var area: bool = false


static func create(series: PackedFloat32Array, tint: Color, height: float = 110.0, bottom_labels: PackedStringArray = [],
		as_area: bool = false) -> OsBars:
	var chart: OsBars = OsBars.new()
	chart.custom_minimum_size = Vector2(120, height)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chart.values = series
	chart.labels = bottom_labels
	chart.color = tint
	chart.area = as_area
	return chart


func _draw() -> void:
	if values.is_empty():
		return
	var label_height: float = 18.0 if not labels.is_empty() else 0.0
	var plot: Rect2 = Rect2(Vector2(0, 6), Vector2(size.x, size.y - 6 - label_height))
	var top: float = 0.0
	var bottom: float = 0.0
	for value: float in values:
		top = maxf(top, value)
		bottom = minf(bottom, value)
	var span: float = maxf(top - bottom, 0.0001)
	var zero_y: float = plot.position.y + plot.size.y * (top / span)
	draw_line(Vector2(0, zero_y), Vector2(size.x, zero_y), Color(1, 1, 1, 0.12), 1.0)
	var count: int = values.size()
	if area:
		_draw_area(plot, top, span)
	else:
		var slot: float = plot.size.x / float(count)
		var bar_width: float = maxf(2.0, slot * 0.62)
		for i: int in count:
			var value: float = values[i]
			var height: float = absf(value) / span * plot.size.y
			var x: float = plot.position.x + slot * (float(i) + 0.5) - bar_width * 0.5
			var tint: Color = color if value >= 0.0 else OsStyle.DANGER
			var y: float = zero_y - height if value >= 0.0 else zero_y
			var last: bool = i == count - 1
			draw_rect(Rect2(x, y, bar_width, maxf(height, 1.5)), Color(tint, 1.0 if last else 0.7))
			if value >= 0.0 and height > 3.0:
				draw_rect(Rect2(x, y, bar_width, 2.0), tint.lightened(0.45))
	if not labels.is_empty():
		var small: int = OsStyle.SIZE_TINY - 1
		var label_slot: float = size.x / float(labels.size())
		for i: int in labels.size():
			var text: String = labels[i]
			var width: float = UiKit.FONT_BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
			draw_string(UiKit.FONT_BOLD, Vector2(label_slot * (float(i) + 0.5) - width * 0.5, size.y - 3.0), text,
					HORIZONTAL_ALIGNMENT_LEFT, -1, small, OsStyle.TEXT_FAINT)


func _draw_area(plot: Rect2, top: float, span: float) -> void:
	var count: int = values.size()
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in count:
		var x: float = plot.position.x + plot.size.x * (float(i) / float(maxi(count - 1, 1)))
		var y: float = plot.position.y + plot.size.y * ((top - values[i]) / span)
		points.append(Vector2(x, y))
	var fill: PackedVector2Array = points.duplicate()
	fill.append(Vector2(plot.end.x, plot.end.y))
	fill.append(Vector2(plot.position.x, plot.end.y))
	var colors: PackedColorArray = PackedColorArray()
	for point: Vector2 in fill:
		var t: float = clampf((point.y - plot.position.y) / plot.size.y, 0.0, 1.0)
		colors.append(Color(color, lerpf(0.42, 0.02, t)))
	if count > 1:
		draw_polygon(fill, colors)
		draw_polyline(points, Color(color, 0.3), 7.0, true)
		draw_polyline(points, color, 2.5, true)
	draw_circle(points[count - 1], 5.0, color.lightened(0.4))
