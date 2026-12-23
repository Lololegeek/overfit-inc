class_name GpuArt
extends Control
## Dessin d'une carte graphique vue de face : carénage, ventilateurs qui
## tournent quand la machine sert un modèle, et « × N » s'il y en a plusieurs.

var count: int = 1
var tint: Color = OsStyle.ACCENT
var spinning: bool = false
var _angle: float = 0.0


static func create(gpu_count: int, color: Color, running: bool, width: float = 190.0) -> GpuArt:
	var art: GpuArt = GpuArt.new()
	art.custom_minimum_size = Vector2(width, width * 0.55)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.count = gpu_count
	art.tint = color
	art.spinning = running
	return art


func _process(delta: float) -> void:
	if spinning and is_visible_in_tree():
		_angle = fmod(_angle + delta * 6.0, TAU)
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var stacked: int = mini(count, 3)
	for layer: int in range(stacked - 1, -1, -1):
		var offset: Vector2 = Vector2(layer * 8.0, -layer * 8.0)
		_card(Rect2(Vector2(4, 14) + offset, Vector2(w - 28, h - 26)), layer == 0)
	if count > 1:
		var text: String = "× %d" % count
		var font_size: int = int(h * 0.2)
		var text_width: float = UiKit.FONT_BLACK.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var badge: Rect2 = Rect2(Vector2(w - text_width - 22, 0), Vector2(text_width + 16, font_size + 8))
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = tint
		box.set_corner_radius_all(int(badge.size.y * 0.5))
		draw_style_box(box, badge)
		draw_string(UiKit.FONT_BLACK, badge.position + Vector2(8, font_size), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, OsStyle.INK)


func _card(rect: Rect2, front: bool) -> void:
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = Color(0.16, 0.16, 0.22) if front else Color(0.11, 0.11, 0.16)
	body.border_color = Color(tint, 0.7 if front else 0.3)
	body.set_border_width_all(2)
	body.set_corner_radius_all(10)
	body.shadow_color = Color(0, 0, 0, 0.35)
	body.shadow_size = 8
	draw_style_box(body, rect)
	if not front:
		return
	# Liseré lumineux et connecteur PCIe doré.
	draw_rect(Rect2(rect.position + Vector2(12, rect.size.y - 6), Vector2(rect.size.x * 0.5, 3)), Color(tint, 0.9))
	draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.18, rect.size.y + 1), Vector2(rect.size.x * 0.42, 6)), Color(0.85, 0.7, 0.3))
	var fan_radius: float = minf(rect.size.y * 0.36, rect.size.x * 0.2)
	for i: int in 2:
		var center: Vector2 = rect.position + Vector2(rect.size.x * (0.3 + 0.4 * i), rect.size.y * 0.48)
		draw_circle(center, fan_radius + 3, Color(0.06, 0.06, 0.09))
		for blade: int in 7:
			var a: float = _angle + TAU * blade / 7.0
			var tip: Vector2 = center + Vector2(cos(a), sin(a)) * fan_radius
			var side: Vector2 = center + Vector2(cos(a + 0.55), sin(a + 0.55)) * fan_radius * 0.8
			draw_colored_polygon(PackedVector2Array([center, tip, side]), Color(0.32, 0.33, 0.42))
		draw_circle(center, fan_radius * 0.3, tint.darkened(0.2))
		draw_arc(center, fan_radius + 2, 0.0, TAU, 32, Color(1, 1, 1, 0.12), 1.5, true)
