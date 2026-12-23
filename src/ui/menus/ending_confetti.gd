class_name EndingConfetti
extends Control
## Pluie de confettis dessinés pour l'écran de victoire : des petits
## rectangles colorés qui tombent en tournoyant, puis recommencent en haut.
## Ignore la souris ; s'arrête quand l'écran est caché.

const COUNT: int = 90
const COLORS: Array[Color] = [Color(0.98, 0.78, 0.3), Color(0.6, 0.55, 1.0), Color(0.36, 0.86, 0.62),
	Color(0.98, 0.45, 0.68), Color(0.3, 0.86, 0.98)]

var _pieces: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	name = "Confetti"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 2026


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _pieces.is_empty():
		for i: int in COUNT:
			_pieces.append(_new_piece(true))
	for piece: Dictionary in _pieces:
		piece["y"] = float(piece["y"]) + float(piece["speed"]) * delta
		piece["x"] = float(piece["x"]) + sin(float(piece["y"]) * 0.01 + float(piece["phase"])) * 30.0 * delta
		piece["spin"] = float(piece["spin"]) + float(piece["turn"]) * delta
		if float(piece["y"]) > size.y + 20.0:
			piece.merge(_new_piece(false), true)
	queue_redraw()


func _new_piece(anywhere: bool) -> Dictionary:
	return {
		"x": _rng.randf_range(0.0, maxf(size.x, 1.0)),
		"y": _rng.randf_range(-size.y, size.y) if anywhere else _rng.randf_range(-60.0, -10.0),
		"speed": _rng.randf_range(60.0, 150.0),
		"phase": _rng.randf_range(0.0, TAU),
		"spin": _rng.randf_range(0.0, TAU),
		"turn": _rng.randf_range(-4.0, 4.0),
		"color": COLORS[_rng.randi_range(0, COLORS.size() - 1)],
		"size": Vector2(_rng.randf_range(6.0, 11.0), _rng.randf_range(10.0, 16.0)),
	}


func _draw() -> void:
	for piece: Dictionary in _pieces:
		var spin: float = float(piece["spin"])
		var piece_size: Vector2 = piece["size"]
		# Le confetti tourne sur lui-même : sa largeur apparente varie.
		var width: float = piece_size.x * absf(cos(spin))
		draw_set_transform(Vector2(float(piece["x"]), float(piece["y"])), spin * 0.3)
		draw_rect(Rect2(Vector2(-width * 0.5, -piece_size.y * 0.5), Vector2(maxf(width, 1.0), piece_size.y)), piece["color"])
	draw_set_transform(Vector2.ZERO)
