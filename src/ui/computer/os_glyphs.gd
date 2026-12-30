class_name OsGlyphs
extends RefCounted
## Pictogrammes des applications d'Overfit OS, dessinés en formes simples
## (traits, disques, polygones) dans un carré de côté `s` : pas d'image à
## charger, net à toutes les tailles, léger sur le web et le téléphone.

const INK: Color = Color(1, 1, 1, 0.96)


static func draw(canvas: CanvasItem, glyph: StringName, s: float, tint: Color) -> void:
	var shade: Color = tint.darkened(0.45)
	match glyph:
		&"mail":
			_mail(canvas, s, shade)
		&"goals":
			_target(canvas, s, shade)
		&"client_hub":
			_briefcase(canvas, s, shade)
		&"gpu_manager":
			_chip(canvas, s, shade)
		&"overfit_cloud":
			_cloud(canvas, s, shade)
		&"lab":
			_flask(canvas, s, shade)
		&"agentops":
			_sparkles(canvas, s)
		&"robofab":
			_robot(canvas, s, shade)
		&"persona":
			_bubble_face(canvas, s, shade)
		&"bidule":
			_charm(canvas, s, shade)
		&"bank":
			_bank(canvas, s)
		&"cloud_shop":
			_rack(canvas, s, shade)
		&"matos":
			_crate(canvas, s, shade)
		&"monte_tout":
			_screwdriver(canvas, s, shade)
		&"linkedout":
			_person(canvas, s)
		&"pitchr":
			_rocket(canvas, s, shade)
		&"pioupiou":
			_bird(canvas, s, shade)
		&"gratte_cloud":
			_skyscraper(canvas, s, shade)
		&"agencies":
			_map_pin(canvas, s, shade)
		&"folies":
			_gem(canvas, s, shade)
		&"leaderboard":
			_trophy(canvas, s)
		&"saves":
			_floppy(canvas, s, shade)
		&"street":
			_storefront(canvas, s, shade)
		&"car":
			_car(canvas, s, shade)
		&"challenges":
			_calendar(canvas, s, shade)
		&"level":
			_chevrons(canvas, s)
		_:
			canvas.draw_circle(P(0.5, 0.5, s), s * 0.18, INK)


static func P(x: float, y: float, s: float) -> Vector2:
	return Vector2(x, y) * s


static func _poly(canvas: CanvasItem, points: Array, s: float, color: Color) -> void:
	var packed: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		packed.append(point * s)
	canvas.draw_colored_polygon(packed, color)


static func _round_rect(canvas: CanvasItem, rect: Rect2, s: float, radius: float, color: Color,
		outline: float = 0.0) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(int(radius * s))
	box.anti_aliasing = true
	if outline > 0.0:
		box.draw_center = false
		box.border_color = color
		box.set_border_width_all(maxi(1, int(outline * s)))
	else:
		box.bg_color = color
	canvas.draw_style_box(box, Rect2(rect.position * s, rect.size * s))


static func _line(canvas: CanvasItem, a: Vector2, b: Vector2, s: float, color: Color, width: float) -> void:
	canvas.draw_line(a * s, b * s, color, width * s, true)


static func _mail(canvas: CanvasItem, s: float, shade: Color) -> void:
	_round_rect(canvas, Rect2(0.2, 0.3, 0.6, 0.42), s, 0.06, INK)
	_line(canvas, Vector2(0.23, 0.34), Vector2(0.5, 0.54), s, shade, 0.05)
	_line(canvas, Vector2(0.77, 0.34), Vector2(0.5, 0.54), s, shade, 0.05)


static func _skyscraper(canvas: CanvasItem, s: float, shade: Color) -> void:
	_line(canvas, Vector2(0.5, 0.1), Vector2(0.5, 0.26), s, INK, 0.04)
	_round_rect(canvas, Rect2(0.37, 0.24, 0.26, 0.24), s, 0.03, INK)
	_round_rect(canvas, Rect2(0.29, 0.44, 0.42, 0.4), s, 0.03, INK)
	for row: int in 4:
		_line(canvas, Vector2(0.37, 0.53 + row * 0.08), Vector2(0.63, 0.53 + row * 0.08), s, shade, 0.032)
	_line(canvas, Vector2(0.43, 0.33), Vector2(0.57, 0.33), s, shade, 0.032)
	_line(canvas, Vector2(0.43, 0.4), Vector2(0.57, 0.4), s, shade, 0.032)
	_line(canvas, Vector2(0.18, 0.85), Vector2(0.82, 0.85), s, INK, 0.045)


static func _map_pin(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_circle(P(0.5, 0.4, s), s * 0.22, INK)
	_poly(canvas, [Vector2(0.31, 0.5), Vector2(0.69, 0.5), Vector2(0.5, 0.82)], s, INK)
	canvas.draw_circle(P(0.5, 0.4, s), s * 0.1, shade)
	_line(canvas, Vector2(0.28, 0.85), Vector2(0.72, 0.85), s, INK, 0.04)


static func _target(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_circle(P(0.5, 0.52, s), s * 0.3, INK)
	canvas.draw_circle(P(0.5, 0.52, s), s * 0.21, shade)
	canvas.draw_circle(P(0.5, 0.52, s), s * 0.13, INK)
	canvas.draw_circle(P(0.5, 0.52, s), s * 0.05, shade)
	_line(canvas, Vector2(0.5, 0.52), Vector2(0.78, 0.24), s, INK, 0.045)
	_poly(canvas, [Vector2(0.78, 0.18), Vector2(0.84, 0.24), Vector2(0.74, 0.28)], s, INK)


static func _briefcase(canvas: CanvasItem, s: float, shade: Color) -> void:
	_round_rect(canvas, Rect2(0.38, 0.22, 0.24, 0.14), s, 0.04, INK, 0.05)
	_round_rect(canvas, Rect2(0.18, 0.32, 0.64, 0.42), s, 0.07, INK)
	_line(canvas, Vector2(0.18, 0.5), Vector2(0.82, 0.5), s, shade, 0.04)
	_round_rect(canvas, Rect2(0.45, 0.46, 0.1, 0.09), s, 0.02, shade)


static func _chip(canvas: CanvasItem, s: float, shade: Color) -> void:
	for i: int in 4:
		var t: float = 0.3 + i * 0.13
		_line(canvas, Vector2(t, 0.14), Vector2(t, 0.86), s, INK, 0.04)
		_line(canvas, Vector2(0.14, t), Vector2(0.86, t), s, INK, 0.04)
	_round_rect(canvas, Rect2(0.24, 0.24, 0.52, 0.52), s, 0.07, INK)
	_round_rect(canvas, Rect2(0.36, 0.36, 0.28, 0.28), s, 0.04, shade)


static func _cloud(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_circle(P(0.38, 0.55, s), s * 0.15, INK)
	canvas.draw_circle(P(0.55, 0.45, s), s * 0.19, INK)
	canvas.draw_circle(P(0.68, 0.58, s), s * 0.13, INK)
	_round_rect(canvas, Rect2(0.24, 0.55, 0.57, 0.16), s, 0.08, INK)
	_line(canvas, Vector2(0.42, 0.6), Vector2(0.62, 0.6), s, shade, 0.04)


static func _flask(canvas: CanvasItem, s: float, shade: Color) -> void:
	_poly(canvas, [Vector2(0.42, 0.18), Vector2(0.58, 0.18), Vector2(0.58, 0.4), Vector2(0.78, 0.76),
			Vector2(0.74, 0.82), Vector2(0.26, 0.82), Vector2(0.22, 0.76), Vector2(0.42, 0.4)], s, INK)
	_poly(canvas, [Vector2(0.33, 0.6), Vector2(0.67, 0.6), Vector2(0.73, 0.76), Vector2(0.27, 0.76)], s, shade)
	canvas.draw_circle(P(0.44, 0.68, s), s * 0.03, INK)
	canvas.draw_circle(P(0.57, 0.65, s), s * 0.02, INK)
	_line(canvas, Vector2(0.38, 0.18), Vector2(0.62, 0.18), s, INK, 0.05)


static func _star(canvas: CanvasItem, center: Vector2, r: float, s: float) -> void:
	var t: float = r * 0.3
	_poly(canvas, [center + Vector2(0, -r), center + Vector2(t, -t), center + Vector2(r, 0), center + Vector2(t, t),
			center + Vector2(0, r), center + Vector2(-t, t), center + Vector2(-r, 0), center + Vector2(-t, -t)], s, INK)


static func _sparkles(canvas: CanvasItem, s: float) -> void:
	_star(canvas, Vector2(0.44, 0.54), 0.3, s)
	_star(canvas, Vector2(0.74, 0.28), 0.14, s)
	_star(canvas, Vector2(0.74, 0.76), 0.09, s)


static func _robot(canvas: CanvasItem, s: float, shade: Color) -> void:
	_line(canvas, Vector2(0.5, 0.16), Vector2(0.5, 0.28), s, INK, 0.04)
	canvas.draw_circle(P(0.5, 0.15, s), s * 0.05, INK)
	_round_rect(canvas, Rect2(0.22, 0.28, 0.56, 0.46), s, 0.12, INK)
	_round_rect(canvas, Rect2(0.3, 0.38, 0.4, 0.18), s, 0.08, shade)
	canvas.draw_circle(P(0.4, 0.47, s), s * 0.045, INK)
	canvas.draw_circle(P(0.6, 0.47, s), s * 0.045, INK)
	_round_rect(canvas, Rect2(0.14, 0.42, 0.06, 0.16), s, 0.03, INK)
	_round_rect(canvas, Rect2(0.8, 0.42, 0.06, 0.16), s, 0.03, INK)
	_line(canvas, Vector2(0.42, 0.64), Vector2(0.58, 0.64), s, shade, 0.035)


static func _bubble_face(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_circle(P(0.5, 0.46, s), s * 0.3, INK)
	_poly(canvas, [Vector2(0.3, 0.64), Vector2(0.42, 0.72), Vector2(0.22, 0.84)], s, INK)
	canvas.draw_circle(P(0.4, 0.42, s), s * 0.045, shade)
	canvas.draw_circle(P(0.6, 0.42, s), s * 0.045, shade)
	canvas.draw_arc(P(0.5, 0.48, s), s * 0.13, 0.35, PI - 0.35, 12, shade, s * 0.045, true)


static func _charm(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_arc(P(0.5, 0.2, s), s * 0.09, 0.0, TAU, 20, INK, s * 0.045, true)
	canvas.draw_circle(P(0.5, 0.56, s), s * 0.27, INK)
	canvas.draw_circle(P(0.5, 0.56, s), s * 0.2, shade)
	_round_rect(canvas, Rect2(0.4, 0.5, 0.06, 0.1), s, 0.03, INK)
	_round_rect(canvas, Rect2(0.54, 0.5, 0.06, 0.1), s, 0.03, INK)
	canvas.draw_arc(P(0.5, 0.62, s), s * 0.06, 0.3, PI - 0.3, 8, INK, s * 0.03, true)
	canvas.draw_circle(P(0.31, 0.36, s), s * 0.07, INK)
	canvas.draw_circle(P(0.69, 0.36, s), s * 0.07, INK)


static func _bank(canvas: CanvasItem, s: float) -> void:
	_poly(canvas, [Vector2(0.5, 0.16), Vector2(0.84, 0.36), Vector2(0.16, 0.36)], s, INK)
	for x: float in [0.25, 0.42, 0.58, 0.75]:
		_round_rect(canvas, Rect2(x - 0.04, 0.4, 0.08, 0.3), s, 0.02, INK)
	_round_rect(canvas, Rect2(0.16, 0.72, 0.68, 0.08), s, 0.02, INK)


static func _rack(canvas: CanvasItem, s: float, shade: Color) -> void:
	for i: int in 3:
		var y: float = 0.2 + i * 0.21
		_round_rect(canvas, Rect2(0.2, y, 0.6, 0.17), s, 0.04, INK)
		canvas.draw_circle(P(0.3, y + 0.085, s), s * 0.03, shade)
		_line(canvas, Vector2(0.45, y + 0.085), Vector2(0.7, y + 0.085), s, shade, 0.03)


## Tournevis en diagonale et tête de vis.
static func _screwdriver(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_line(P(0.3, 0.7, s), P(0.55, 0.45, s), INK, s * 0.075, true)
	canvas.draw_line(P(0.55, 0.45, s), P(0.78, 0.22, s), INK, s * 0.2, true)
	canvas.draw_line(P(0.62, 0.38, s), P(0.72, 0.28, s), shade, s * 0.05, true)
	canvas.draw_circle(P(0.27, 0.73, s), s * 0.13, INK)
	canvas.draw_line(P(0.21, 0.79, s), P(0.33, 0.67, s), shade, s * 0.04, true)
	canvas.draw_line(P(0.21, 0.67, s), P(0.33, 0.79, s), shade, s * 0.04, true)


static func _crate(canvas: CanvasItem, s: float, shade: Color) -> void:
	_poly(canvas, [Vector2(0.5, 0.16), Vector2(0.84, 0.32), Vector2(0.5, 0.48), Vector2(0.16, 0.32)], s, INK)
	_poly(canvas, [Vector2(0.16, 0.36), Vector2(0.48, 0.52), Vector2(0.48, 0.86), Vector2(0.16, 0.7)], s, INK)
	_poly(canvas, [Vector2(0.52, 0.52), Vector2(0.84, 0.36), Vector2(0.84, 0.7), Vector2(0.52, 0.86)], s, Color(INK, 0.72))
	_line(canvas, Vector2(0.33, 0.24), Vector2(0.67, 0.4), s, shade, 0.035)


static func _person(canvas: CanvasItem, s: float) -> void:
	canvas.draw_circle(P(0.5, 0.36, s), s * 0.15, INK)
	_poly(canvas, [Vector2(0.22, 0.82), Vector2(0.26, 0.64), Vector2(0.38, 0.56), Vector2(0.62, 0.56),
			Vector2(0.74, 0.64), Vector2(0.78, 0.82)], s, INK)


static func _rocket(canvas: CanvasItem, s: float, shade: Color) -> void:
	_poly(canvas, [Vector2(0.5, 0.12), Vector2(0.62, 0.3), Vector2(0.62, 0.66), Vector2(0.38, 0.66), Vector2(0.38, 0.3)], s, INK)
	_poly(canvas, [Vector2(0.38, 0.5), Vector2(0.26, 0.7), Vector2(0.38, 0.66)], s, INK)
	_poly(canvas, [Vector2(0.62, 0.5), Vector2(0.74, 0.7), Vector2(0.62, 0.66)], s, INK)
	canvas.draw_circle(P(0.5, 0.38, s), s * 0.06, shade)
	_poly(canvas, [Vector2(0.43, 0.7), Vector2(0.57, 0.7), Vector2(0.5, 0.88)], s, Color(1.0, 0.78, 0.35))


static func _bird(canvas: CanvasItem, s: float, shade: Color) -> void:
	canvas.draw_circle(P(0.46, 0.56, s), s * 0.24, INK)
	canvas.draw_circle(P(0.6, 0.34, s), s * 0.13, INK)
	_poly(canvas, [Vector2(0.7, 0.3), Vector2(0.84, 0.35), Vector2(0.7, 0.39)], s, Color(1.0, 0.78, 0.35))
	canvas.draw_circle(P(0.63, 0.32, s), s * 0.025, shade)
	_poly(canvas, [Vector2(0.28, 0.5), Vector2(0.5, 0.58), Vector2(0.3, 0.7)], s, Color(shade, 0.55))
	_poly(canvas, [Vector2(0.24, 0.62), Vector2(0.1, 0.56), Vector2(0.2, 0.7)], s, INK)


static func _gem(canvas: CanvasItem, s: float, shade: Color) -> void:
	_poly(canvas, [Vector2(0.3, 0.24), Vector2(0.7, 0.24), Vector2(0.84, 0.42), Vector2(0.5, 0.84), Vector2(0.16, 0.42)], s, INK)
	_line(canvas, Vector2(0.16, 0.42), Vector2(0.84, 0.42), s, shade, 0.03)
	_line(canvas, Vector2(0.4, 0.42), Vector2(0.5, 0.82), s, shade, 0.025)
	_line(canvas, Vector2(0.6, 0.42), Vector2(0.5, 0.82), s, shade, 0.025)
	_line(canvas, Vector2(0.4, 0.42), Vector2(0.45, 0.25), s, shade, 0.025)
	_line(canvas, Vector2(0.6, 0.42), Vector2(0.55, 0.25), s, shade, 0.025)


static func _trophy(canvas: CanvasItem, s: float) -> void:
	_poly(canvas, [Vector2(0.3, 0.2), Vector2(0.7, 0.2), Vector2(0.66, 0.46), Vector2(0.56, 0.56),
			Vector2(0.44, 0.56), Vector2(0.34, 0.46)], s, INK)
	canvas.draw_arc(P(0.3, 0.32, s), s * 0.09, PI * 0.5, PI * 1.5, 12, INK, s * 0.045, true)
	canvas.draw_arc(P(0.7, 0.32, s), s * 0.09, -PI * 0.5, PI * 0.5, 12, INK, s * 0.045, true)
	_round_rect(canvas, Rect2(0.46, 0.55, 0.08, 0.15), s, 0.01, INK)
	_round_rect(canvas, Rect2(0.32, 0.7, 0.36, 0.1), s, 0.03, INK)


static func _floppy(canvas: CanvasItem, s: float, shade: Color) -> void:
	_poly(canvas, [Vector2(0.2, 0.2), Vector2(0.7, 0.2), Vector2(0.8, 0.3), Vector2(0.8, 0.8), Vector2(0.2, 0.8)], s, INK)
	_round_rect(canvas, Rect2(0.32, 0.2, 0.32, 0.18), s, 0.02, shade)
	_round_rect(canvas, Rect2(0.52, 0.23, 0.07, 0.12), s, 0.01, INK)
	_round_rect(canvas, Rect2(0.3, 0.52, 0.4, 0.24), s, 0.03, Color(shade, 0.35))


## Vitrine avec auvent rayé (la rue).
static func _storefront(canvas: CanvasItem, s: float, shade: Color) -> void:
	_round_rect(canvas, Rect2(0.22, 0.4, 0.56, 0.38), s, 0.03, INK)
	for i: int in 4:
		var x: float = 0.2 + i * 0.15
		_poly(canvas, [Vector2(x, 0.26), Vector2(x + 0.15, 0.26), Vector2(x + 0.15, 0.4), Vector2(x, 0.4)], s,
				INK if i % 2 == 0 else shade)
	_round_rect(canvas, Rect2(0.28, 0.48, 0.22, 0.18), s, 0.02, shade)
	_round_rect(canvas, Rect2(0.56, 0.5, 0.14, 0.28), s, 0.02, shade)


## Voiture vue de profil.
static func _car(canvas: CanvasItem, s: float, shade: Color) -> void:
	_poly(canvas, [Vector2(0.32, 0.46), Vector2(0.4, 0.32), Vector2(0.64, 0.32), Vector2(0.72, 0.46)], s, INK)
	_round_rect(canvas, Rect2(0.16, 0.44, 0.68, 0.18), s, 0.06, INK)
	_poly(canvas, [Vector2(0.42, 0.36), Vector2(0.5, 0.36), Vector2(0.5, 0.45), Vector2(0.37, 0.45)], s, shade)
	_poly(canvas, [Vector2(0.54, 0.36), Vector2(0.62, 0.36), Vector2(0.67, 0.45), Vector2(0.54, 0.45)], s, shade)
	for x: float in [0.32, 0.68]:
		canvas.draw_circle(P(x, 0.63, s), s * 0.085, shade)
		canvas.draw_circle(P(x, 0.63, s), s * 0.04, INK)


## Calendrier avec une coche (défis de la semaine).
static func _calendar(canvas: CanvasItem, s: float, shade: Color) -> void:
	_round_rect(canvas, Rect2(0.22, 0.26, 0.56, 0.52), s, 0.06, INK)
	_round_rect(canvas, Rect2(0.22, 0.26, 0.56, 0.12), s, 0.06, shade)
	for x: float in [0.34, 0.66]:
		_line(canvas, Vector2(x, 0.2), Vector2(x, 0.3), s, INK, 0.05)
	_line(canvas, Vector2(0.36, 0.58), Vector2(0.46, 0.67), s, shade, 0.06)
	_line(canvas, Vector2(0.46, 0.67), Vector2(0.65, 0.47), s, shade, 0.06)


## Deux chevrons vers le haut (montée de niveau).
static func _chevrons(canvas: CanvasItem, s: float) -> void:
	for y: float in [0.3, 0.5]:
		_line(canvas, Vector2(0.28, y + 0.18), Vector2(0.5, y), s, INK, 0.08)
		_line(canvas, Vector2(0.5, y), Vector2(0.72, y + 0.18), s, INK, 0.08)
