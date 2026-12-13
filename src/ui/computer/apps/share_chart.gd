class_name ShareChart
extends Control
## Petite courbe du cours de l'action (les derniers jours).

const LINE_WIDTH: float = 2.0

var prices: Array[float] = []
var color: Color = OsStyle.SUCCESS


static func build(values: Array[float], line_color: Color) -> ShareChart:
	var chart: ShareChart = ShareChart.new()
	chart.prices = values
	chart.color = line_color
	chart.custom_minimum_size = Vector2(0, 90)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return chart


func _draw() -> void:
	if prices.size() < 2:
		return
	var low: float = prices.min()
	var high: float = prices.max()
	var span: float = maxf(high - low, 0.0001)
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in prices.size():
		var x: float = size.x * i / float(prices.size() - 1)
		var y: float = size.y - (prices[i] - low) / span * (size.y - 8.0) - 4.0
		points.append(Vector2(x, y))
	draw_polyline(points, color, LINE_WIDTH, true)
