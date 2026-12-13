class_name StreetBuilder
extends RefCounted
## Construit la rue : sol, route et ses pointillés, trottoirs, bâtiments,
## silhouettes d'immeubles au loin, limites invisibles, décors, textes et
## objets drôles. Les grandes surfaces sont texturées (SurfaceLibrary).

const CURB_WIDTH: float = 0.3
const CURB_TINT: Color = Color(0.92, 0.92, 0.9)
const LINE_COLOR: Color = Color(0.95, 0.9, 0.7)
const DASH_LENGTH: float = 3.0
const DASH_GAP: float = 4.0
const SKYLINE_COLOR: Color = Color(0.32, 0.34, 0.42)
const SKYLINE_DEPTH: float = 14.0
const SKYLINE_WINDOW: StringName = &"window_far"
## Volume de la rumeur de la ville, partout dans la rue.
const AMBIENCE_DB: float = -16.0
const SKYLINE_SURFACES: Array[StringName] = [&"concrete", &"facade_tiles", &"red_brick", &"plaster"]


static func build(street: StreetDef, props: PropCatalog, people: PeopleCatalog = null) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Street"
	_ground(root, street)
	_bounds(root, street)
	_skyline(root, street, props)
	var buildings: Node3D = Node3D.new()
	buildings.name = "Buildings"
	root.add_child(buildings)
	for building: BuildingDef in street.buildings:
		buildings.add_child(BuildingBuilder.build(building, props, people))
	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	SceneKit.place_all(decor, PigeonFlock.without_pigeons(street.placements), props)
	var flock: PigeonFlock = PigeonFlock.new()
	flock.setup(PigeonFlock.take_pigeons(street.placements), props)
	root.add_child(flock)
	SceneKit.add_signs(decor, street.signs)
	var passers_by: Node3D = Node3D.new()
	passers_by.name = "People"
	root.add_child(passers_by)
	PersonBuilder.place_all(passers_by, street.people, people)
	if people != null and people.falls != null:
		var falls: RoofFallDirector = RoofFallDirector.new()
		falls.setup(street, people)
		root.add_child(falls)
	if people != null and people.walkers != null and people.walkers.count > 0:
		var walkers: StreetWalkers = StreetWalkers.new()
		walkers.setup(street, people)
		root.add_child(walkers)
	root.add_child(LoopingSound.create(&"city_loop", false, AMBIENCE_DB))
	var talks: Node3D = Node3D.new()
	talks.name = "Talks"
	root.add_child(talks)
	SceneKit.add_talks(talks, street.talks)
	return root


static func _ground(root: Node3D, street: StreetDef) -> void:
	var ground: Node3D = Node3D.new()
	ground.name = "Ground"
	root.add_child(ground)
	SceneKit.surface_block(ground, Vector3(street.ground_size.x, 0.2, street.ground_size.y), Vector3(0, -0.1, 0),
			&"grass", Color.WHITE.lerp(street.ground_color, 0.25))
	SceneKit.surface_block(ground, Vector3(street.road_length, 0.02, street.road_width), Vector3(0, 0.01, 0),
			&"asphalt", Color.WHITE, false)
	var walk_z: float = (street.road_width + street.sidewalk_width) * 0.5
	for side: float in [-1.0, 1.0]:
		SceneKit.surface_block(ground, Vector3(street.road_length, 0.05, street.sidewalk_width - CURB_WIDTH),
				Vector3(0, 0.025, side * (walk_z + CURB_WIDTH * 0.5)), &"pavement")
		SceneKit.surface_block(ground, Vector3(street.road_length, 0.07, CURB_WIDTH),
				Vector3(0, 0.035, side * (street.road_width * 0.5 + CURB_WIDTH * 0.5)), &"concrete", CURB_TINT)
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


static func _skyline(root: Node3D, street: StreetDef, props: PropCatalog) -> void:
	var skyline: Node3D = Node3D.new()
	skyline.name = "Skyline"
	root.add_child(skyline)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 0x0F17
	var rect: Rect2 = street.bounds
	var windows: Array[Transform3D] = []
	for z: float in [rect.position.y - 22.0, rect.end.y + 22.0]:
		# Les immeubles du fond regardent la rue.
		var facing: float = 1.0 if z < 0.0 else -1.0
		var basis: Basis = Basis.IDENTITY if facing > 0.0 else Basis(Vector3.UP, PI)
		var x: float = rect.position.x - 20.0
		while x < rect.end.x + 20.0:
			var width: float = rng.randf_range(10.0, 22.0)
			var height: float = rng.randf_range(12.0, 45.0)
			var tone: Color = SKYLINE_COLOR.lightened(rng.randf_range(-0.12, 0.12))
			SceneKit.surface_block(skyline, Vector3(width, height, SKYLINE_DEPTH), Vector3(x + width * 0.5, height * 0.5, z),
					SKYLINE_SURFACES[rng.randi() % SKYLINE_SURFACES.size()], tone.lightened(0.45), false)
			var front: float = z + facing * SKYLINE_DEPTH * 0.5
			var columns: int = floori((width - 1.5) / FacadeLayout.WINDOW_STEP)
			var y: float = FacadeLayout.WINDOW_SILL
			while y + FacadeLayout.WINDOW_SIZE.y < height - 0.6:
				for column: int in columns:
					var offset: float = (float(column) - float(columns - 1) * 0.5) * FacadeLayout.WINDOW_STEP
					windows.append(Transform3D(basis, Vector3(x + width * 0.5 + offset, y, front)))
				y += FacadeLayout.FLOOR_HEIGHT
			x += width + rng.randf_range(2.0, 8.0)
	var window_prop: PropDef = props.find(SKYLINE_WINDOW)
	if window_prop != null and not windows.is_empty():
		skyline.add_child(PropBuilder.build_row(window_prop, Color(0, 0, 0, 0), windows, false))
