class_name TrayLayout
extends RefCounted
## Range les pièces en vrac sur l'établi, en rangées, à gauche et à droite de
## la machine. Ce qui ne rentre pas attend qu'une place se libère.

const GAP: float = 0.018

var _zones: Array[Rect2] = []
var _taken: Array[Rect2] = []
var _cursors: Array[Vector2] = []
var _rows: Array[float] = []


## `zones` : rectangles libres (x, z) du plateau.
func _init(zones: Array[Rect2]) -> void:
	_zones = zones
	for zone: Rect2 in zones:
		_cursors.append(zone.position)
		_rows.append(0.0)


## Place un objet d'emprise `size` ; rend son coin, ou Vector2.INF s'il n'y a plus de place.
func take(size: Vector2) -> Vector2:
	for i: int in _zones.size():
		var zone: Rect2 = _zones[i]
		if size.x > zone.size.x or size.y > zone.size.y:
			continue
		if _cursors[i].x + size.x > zone.end.x:
			_cursors[i] = Vector2(zone.position.x, _cursors[i].y + _rows[i] + GAP)
			_rows[i] = 0.0
		if _cursors[i].y + size.y > zone.end.y:
			continue
		var corner: Vector2 = _cursors[i]
		_cursors[i].x += size.x + GAP
		_rows[i] = maxf(_rows[i], size.y)
		_taken.append(Rect2(corner, size))
		return corner
	return Vector2.INF


func taken() -> Array[Rect2]:
	return _taken
