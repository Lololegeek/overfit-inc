class_name WallBuilder
extends RefCounted
## Construit un mur plein percé d'ouvertures (porte, vitrines) : le mur est
## découpé en quelques blocs texturés qui contournent les trous, chacun avec sa
## collision. Repère du mur : x en travers (gauche → droite vu de dehors),
## y vers le haut depuis le sol, face extérieure en z = 0 et épaisseur vers -z.
## Invisible, il ne garde que ses collisions (façade habillée par un kit).


## Pose le mur dans `parent` et renvoie son nœud.
static func build(parent: Node3D, width: float, height: float, thickness: float, openings: Array[Rect2],
		placement: Transform3D, surface: StringName, tint: Color, visible: bool = true) -> Node3D:
	var wall: Node3D = Node3D.new()
	wall.name = "Wall"
	wall.transform = placement
	parent.add_child(wall, true)
	for piece: Rect2 in pieces(width, height, openings):
		var size: Vector3 = Vector3(piece.size.x, piece.size.y, thickness)
		var center: Vector3 = Vector3(piece.get_center().x, piece.get_center().y, -thickness * 0.5)
		if visible:
			SceneKit.surface_block(wall, size, center, surface, tint)
		else:
			var body: StaticBody3D = PropBuilder.collision_for(AABB(center - size * 0.5, size))
			wall.add_child(body)
	return wall


## Rectangles pleins du mur (repère x ∈ [-w/2, w/2], y ∈ [0, h]) autour des
## ouvertures. Le mur est coupé en tranches verticales aux bords des ouvertures ;
## deux tranches voisines identiques sont fusionnées.
static func pieces(width: float, height: float, openings: Array[Rect2]) -> Array[Rect2]:
	var half: float = width * 0.5
	var cuts: Array[float] = [-half, half]
	var holes: Array[Rect2] = []
	for opening: Rect2 in openings:
		var clipped: Rect2 = opening.intersection(Rect2(-half, 0.0, width, height))
		if clipped.has_area():
			holes.append(clipped)
			cuts.append(clipped.position.x)
			cuts.append(clipped.end.x)
	cuts.sort()
	var result: Array[Rect2] = []
	var open_start: float = cuts[0]
	var open_spans: Array[Vector2] = []
	for index: int in range(cuts.size() - 1):
		var x0: float = cuts[index]
		var x1: float = cuts[index + 1]
		if x1 - x0 < 0.001:
			continue
		var spans: Array[Vector2] = _solid_spans((x0 + x1) * 0.5, height, holes)
		if spans == open_spans:
			continue
		_flush(result, open_start, x0, open_spans)
		open_start = x0
		open_spans = spans
	_flush(result, open_start, half, open_spans)
	return result


static func _flush(result: Array[Rect2], x0: float, x1: float, spans: Array[Vector2]) -> void:
	if x1 - x0 < 0.001:
		return
	for span: Vector2 in spans:
		result.append(Rect2(x0, span.x, x1 - x0, span.y - span.x))


## Morceaux pleins (bas, haut) d'une tranche verticale à l'abscisse `x`.
static func _solid_spans(x: float, height: float, holes: Array[Rect2]) -> Array[Vector2]:
	var crossing: Array[Rect2] = []
	for hole: Rect2 in holes:
		if x > hole.position.x and x < hole.end.x:
			crossing.append(hole)
	crossing.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.y < b.position.y)
	var spans: Array[Vector2] = []
	var y: float = 0.0
	for hole: Rect2 in crossing:
		if hole.position.y > y + 0.001:
			spans.append(Vector2(y, hole.position.y))
		y = maxf(y, hole.end.y)
	if y < height - 0.001:
		spans.append(Vector2(y, height))
	return spans
