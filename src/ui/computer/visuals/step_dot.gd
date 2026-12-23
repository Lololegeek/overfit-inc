class_name StepDot
extends Control
## Point d'une frise d'étapes : rond vert coché si l'étape est faite, rond
## lumineux pour l'étape en cours, petit rond gris sinon. Un trait relie les
## points d'une ligne à l'autre.

enum State { DONE, CURRENT, TODO }

var state: State = State.TODO
var first: bool = false
var last: bool = false
var color: Color = OsStyle.ACCENT


static func create(step_state: State, is_first: bool, is_last: bool, tint: Color = OsStyle.ACCENT) -> StepDot:
	var dot: StepDot = StepDot.new()
	dot.custom_minimum_size = Vector2(30, 30)
	dot.size_flags_vertical = Control.SIZE_FILL
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.state = step_state
	dot.first = is_first
	dot.last = is_last
	dot.color = tint
	return dot


func _draw() -> void:
	var center: Vector2 = size * 0.5
	var line_color: Color = Color(OsStyle.SUCCESS, 0.6) if state == State.DONE else Color(1, 1, 1, 0.12)
	if not first:
		draw_line(Vector2(center.x, 0), Vector2(center.x, center.y), Color(OsStyle.SUCCESS, 0.6) if state != State.TODO else Color(1, 1, 1, 0.12), 2.0)
	if not last:
		draw_line(Vector2(center.x, center.y), Vector2(center.x, size.y), line_color, 2.0)
	match state:
		State.DONE:
			draw_circle(center, 10.0, OsStyle.SUCCESS)
			draw_polyline(PackedVector2Array([center + Vector2(-4.5, 0), center + Vector2(-1, 3.5), center + Vector2(5, -3.5)]),
					OsStyle.INK, 2.5, true)
		State.CURRENT:
			draw_circle(center, 15.0, Color(color, 0.22))
			draw_circle(center, 10.0, color)
			draw_circle(center, 4.0, Color(1, 1, 1))
		State.TODO:
			draw_circle(center, 6.0, Color(1, 1, 1, 0.18))
