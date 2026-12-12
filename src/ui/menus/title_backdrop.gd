class_name TitleBackdrop
extends Control
## Fond animé de l'écran titre : dégradé nuit violette, grille qui défile et
## courbes d'apprentissage qui dérivent. Certaines finissent par remonter :
## c'est de l'overfitting, et c'est le nom de la maison.

const GRID_STEP: float = 64.0
const GRID_SPEED: float = 14.0
const CURVE_COUNT: int = 7
const CURVE_POINTS: int = 48

var _time: float = 0.0
var _curves: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 0x0F17
	for i: int in CURVE_COUNT:
		_curves.append({
			"height": rng.randf_range(0.18, 0.42),
			"base": rng.randf_range(0.45, 0.92),
			"speed": rng.randf_range(0.03, 0.08),
			"phase": rng.randf(),
			"overfit": i % 2 == 0,
			"width": rng.randf_range(1.5, 3.0),
		})


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var area: Vector2 = size
	_draw_gradient(area)
	_draw_grid(area)
	for curve: Dictionary in _curves:
		_draw_curve(area, curve)
	# Vignette : les bords plus sombres ramènent l'œil au centre.
	var edge: Color = Color(UiKit.DEEP, 0.0)
	var dark: Color = Color(UiKit.DEEP, 0.85)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0), Vector2(area.x, area.y * 0.25), Vector2(0, area.y * 0.25)]),
			PackedColorArray([dark, dark, edge, edge]))
	draw_polygon(PackedVector2Array([Vector2(0, area.y * 0.7), Vector2(area.x, area.y * 0.7), area, Vector2(0, area.y)]),
			PackedColorArray([edge, edge, dark, dark]))


func _draw_gradient(area: Vector2) -> void:
	var top: Color = Color(0.07, 0.04, 0.17)
	var bottom: Color = Color(0.02, 0.05, 0.11)
	var glow: Color = Color(0.3, 0.16, 0.62)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(area.x, 0), area, Vector2(0, area.y)]),
			PackedColorArray([top, glow, bottom, top]))


func _draw_grid(area: Vector2) -> void:
	var color: Color = Color(0.62, 0.55, 1.0, 0.07)
	var shift: float = fmod(_time * GRID_SPEED, GRID_STEP)
	var x: float = -shift
	while x < area.x:
		draw_line(Vector2(x, 0), Vector2(x, area.y), color, 1.0)
		x += GRID_STEP
	var y: float = fmod(_time * GRID_SPEED * 0.5, GRID_STEP)
	while y < area.y:
		draw_line(Vector2(0, y), Vector2(area.x, y), color, 1.0)
		y += GRID_STEP


func _draw_curve(area: Vector2, curve: Dictionary) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var progress: float = fmod(_time * float(curve["speed"]) + float(curve["phase"]), 1.0)
	var height: float = area.y * float(curve["height"])
	var base: float = area.y * float(curve["base"])
	var overfit: bool = curve["overfit"]
	for i: int in CURVE_POINTS:
		var t: float = float(i) / float(CURVE_POINTS - 1)
		var loss: float = exp(-4.5 * t)
		if overfit:
			loss += 2.4 * pow(maxf(0.0, t - 0.6), 2.0)
		var wobble: float = sin(t * 18.0 + _time * 1.7 + float(curve["phase"]) * 10.0) * 0.015
		points.append(Vector2(area.x * (t * 1.1 - 0.05 + (progress - 0.5) * 0.25), base - height * (loss + wobble)))
	var color: Color = UiKit.PINK if overfit else UiKit.CYAN
	var alpha: float = 0.12 + 0.1 * sin(progress * TAU)
	draw_polyline(points, Color(color, alpha * 0.4), float(curve["width"]) * 5.0, true)
	draw_polyline(points, Color(color, alpha + 0.1), float(curve["width"]), true)
	if overfit:
		var tip: Vector2 = points[points.size() - 1]
		draw_circle(tip, 10.0, Color(UiKit.GOLD, alpha * 0.6))
		draw_circle(tip, 4.0, Color(UiKit.GOLD, minf(1.0, alpha * 3.0)))
