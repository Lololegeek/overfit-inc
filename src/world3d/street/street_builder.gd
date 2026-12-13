class_name StreetBuilder
extends RefCounted
## Construit la rue : sol, route et ses pointillés, trottoirs, bâtiments,
## silhouettes d'immeubles au loin, limites invisibles, décors, textes et
## objets drôles. Tout est fait de formes simples pour tourner sur téléphone.

const ROAD_COLOR: Color = Color(0.17, 0.17, 0.19)
const SIDEWALK_COLOR: Color = Color(0.58, 0.57, 0.55)
const LINE_COLOR: Color = Color(0.95, 0.9, 0.7)
const DASH_LENGTH: float = 3.0
const DASH_GAP: float = 4.0
const SKYLINE_COLOR: Color = Color(0.32, 0.34, 0.42)


static func build(street: StreetDef, props: PropCatalog) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Street"
	_ground(root, street)
	_bounds(root, street)
	_skyline(root, street)
	var buildings: Node3D = Node3D.new()
	buildings.name = "Buildings"
	root.add_child(buildings)
	for building: BuildingDef in street.buildings:
		buildings.add_child(BuildingBuilder.build(building))
	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	SceneKit.place_all(decor, street.placements, props)
	SceneKit.add_signs(decor, street.signs)
	var talks: Node3D = Node3D.new()
	talks.name = "Talks"
	root.add_child(talks)
	SceneKit.add_talks(talks, street.talks)
	return root


static func _ground(root: Node3D, street: StreetDef) -> void:
	var ground: Node3D = Node3D.new()
	ground.name = "Ground"
	root.add_child(ground)
	SceneKit.block(ground, Vector3(street.ground_size.x, 0.2, street.ground_size.y), Vector3(0, -0.1, 0),
			street.ground_color)
	SceneKit.block(ground, Vector3(street.road_length, 0.02, street.road_width), Vector3(0, 0.01, 0), ROAD_COLOR, false)
	var walk_z: float = (street.road_width + street.sidewalk_width) * 0.5
	for side: float in [-1.0, 1.0]:
		SceneKit.block(ground, Vector3(street.road_length, 0.05, street.sidewalk_width),
				Vector3(0, 0.025, side * walk_z), SIDEWALK_COLOR)
	var x: float = -street.road_length * 0.5 + DASH_GAP
	while x < street.road_length * 0.5 - DASH_LENGTH:
		SceneKit.block(ground, Vector3(DASH_LENGTH, 0.025, 0.18), Vector3(x + DASH_LENGTH * 0.5, 0.02, 0),
				LINE_COLOR, false, 0.2)
		x += DASH_LENGTH + DASH_GAP


static func _bounds(root: Node3D, street: StreetDef) -> void:
	var walls: StaticBody3D = StaticBody3D.new()
	walls.name = "Bounds"
	root.add_child(walls)
	var rect: Rect2 = street.bounds
	var height: float = 6.0
	var pieces: Array[AABB] = [
		AABB(Vector3(rect.position.x - 1.0, 0, rect.position.y - 1.0), Vector3(rect.size.x + 2.0, height, 1.0)),
		AABB(Vector3(rect.position.x - 1.0, 0, rect.end.y), Vector3(rect.size.x + 2.0, height, 1.0)),
		AABB(Vector3(rect.position.x - 1.0, 0, rect.position.y), Vector3(1.0, height, rect.size.y)),
		AABB(Vector3(rect.end.x, 0, rect.position.y), Vector3(1.0, height, rect.size.y)),
	]
	for piece: AABB in pieces:
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = piece.size
		shape.shape = box
		shape.position = piece.get_center()
		walls.add_child(shape)
	# Haies basses le long des limites : on voit pourquoi on ne passe pas.
	for z: float in [rect.position.y - 0.5, rect.end.y + 0.5]:
		SceneKit.block(root, Vector3(rect.size.x + 2.0, 1.1, 0.8), Vector3(rect.get_center().x, 0.55, z),
				Color(0.18, 0.4, 0.2), false)
	for x: float in [rect.position.x - 0.5, rect.end.x + 0.5]:
		SceneKit.block(root, Vector3(0.8, 1.1, rect.size.y + 2.0), Vector3(x, 0.55, rect.get_center().y),
				Color(0.18, 0.4, 0.2), false)


static func _skyline(root: Node3D, street: StreetDef) -> void:
	var skyline: Node3D = Node3D.new()
	skyline.name = "Skyline"
	root.add_child(skyline)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 0x0F17
	var rect: Rect2 = street.bounds
	for z: float in [rect.position.y - 22.0, rect.end.y + 22.0]:
		var x: float = rect.position.x - 20.0
		while x < rect.end.x + 20.0:
			var width: float = rng.randf_range(10.0, 22.0)
			var height: float = rng.randf_range(12.0, 45.0)
			var tone: Color = SKYLINE_COLOR.lightened(rng.randf_range(-0.12, 0.12))
			SceneKit.block(skyline, Vector3(width, height, 14.0), Vector3(x + width * 0.5, height * 0.5, z), tone, false)
			x += width + rng.randf_range(2.0, 8.0)
