class_name RackArt
extends Control
## Baie de serveurs vue de face : une tranche par place du lieu, allumée
## (LED vertes qui scintillent) si un serveur y sert un modèle, grise s'il est
## à l'arrêt, vide sinon. Au-delà de 12 places, la baie passe en grille.

var slots: int = 1
var serving: int = 0
var idle: int = 0
var tint: Color = OsStyle.ACCENT
var _time: float = 0.0


static func create(place_count: int, serving_count: int, idle_count: int, color: Color, width: float = 120.0) -> RackArt:
	var art: RackArt = RackArt.new()
	art.custom_minimum_size = Vector2(width, width * 1.1)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.slots = maxi(1, place_count)
	art.serving = serving_count
	art.idle = idle_count
	art.tint = color
	return art


func _process(delta: float) -> void:
	if serving > 0 and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Color(0.09, 0.09, 0.13)
	frame.border_color = Color(tint, 0.6)
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(8)
	frame.shadow_color = Color(0, 0, 0, 0.35)
	frame.shadow_size = 6
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	var columns: int = 1 if slots <= 12 else ceili(float(slots) / 12.0)
	var rows_count: int = ceili(float(slots) / float(columns))
	var inner: Rect2 = Rect2(Vector2(8, 8), size - Vector2(16, 16))
	var cell: Vector2 = Vector2(inner.size.x / columns, inner.size.y / rows_count)
	for i: int in slots:
		var column: int = i / rows_count
		var row: int = i % rows_count
		var rect: Rect2 = Rect2(inner.position + Vector2(column * cell.x, row * cell.y), cell).grow(-1.5)
		var filled: bool = i < serving + idle
		draw_rect(rect, Color(0.18, 0.18, 0.25) if filled else Color(1, 1, 1, 0.04))
		if not filled:
			continue
		var lit: bool = i < serving
		var led_count: int = 3
		for led: int in led_count:
			var on: bool = lit and fmod(_time * 3.0 + float(i * 7 + led * 3) * 0.37, 1.0) > 0.3
			var center: Vector2 = Vector2(rect.end.x - 6.0 - led * 7.0, rect.get_center().y)
			draw_circle(center, minf(2.5, rect.size.y * 0.22), OsStyle.SUCCESS if on else Color(0.35, 0.35, 0.4))
		draw_rect(Rect2(rect.position + Vector2(5, rect.size.y * 0.35), Vector2(rect.size.x * 0.45, maxf(1.0, rect.size.y * 0.3))),
				Color(tint, 0.6) if lit else Color(1, 1, 1, 0.12))
