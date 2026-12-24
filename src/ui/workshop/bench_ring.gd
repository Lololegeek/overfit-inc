class_name BenchRing
extends Control
## Petit anneau de progression autour du curseur pendant qu'on visse ou qu'on
## presse la pâte.

const RADIUS: float = 24.0
const WIDTH: float = 5.0

var _at: Vector2
var _amount: float = 0.0


func _init() -> void:
	name = "Ring"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_progress(at: Vector2, amount: float) -> void:
	if at == _at and is_equal_approx(amount, _amount):
		return
	_at = at
	_amount = amount
	queue_redraw()


func _draw() -> void:
	if _amount <= 0.0:
		return
	draw_arc(_at, RADIUS, 0.0, TAU, 40, Color(0, 0, 0, 0.45), WIDTH + 2.0, true)
	draw_arc(_at, RADIUS, -PI * 0.5, -PI * 0.5 + TAU * clampf(_amount, 0.0, 1.0), 40, UiKit.MINT, WIDTH, true)
