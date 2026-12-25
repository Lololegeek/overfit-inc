class_name StreetBuilder
extends RefCounted
## Construit la rue : sol, route et ses pointillés, trottoirs, bâtiments,
## silhouettes d'immeubles au loin, limites invisibles, décors, textes et
## objets drôles. Les grandes surfaces sont texturées (SurfaceLibrary).

const CURB_WIDTH: float = 0.3
const CURB_TINT: Color = Color(0.92, 0.92, 0.9)
## Un enrobé un peu plus sombre que la photo : les marquages ressortent.
const ASPHALT_TINT: Color = Color(0.74, 0.74, 0.76)
const LINE_COLOR: Color = Color(0.95, 0.9, 0.7)
const DASH_LENGTH: float = 3.0
const DASH_GAP: float = 4.0
const EDGE_LINE_WIDTH: float = 0.12
const EDGE_LINE_INSET: float = 0.45
const BARRIER: StringName = &"barrier"
## Volume de la rumeur de la ville, partout dans la rue.
const AMBIENCE_DB: float = -16.0


static func build(street: StreetDef, props: PropCatalog, people: PeopleCatalog = null) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Street"
	_ground(root, street)
	_bounds(root, street, props)
	SkylineBuilder.build(root, street.bounds, street.ground_size, street.road_width, street.buildings,
			street.infill_shops, props)
	var buildings: Node3D = Node3D.new()
	buildings.name = "Buildings"
	root.add_child(buildings)
	for building: BuildingDef in street.buildings:
		buildings.add_child(BuildingBuilder.build(building, props, people))
	var decor: Node3D = Node3D.new()
	decor.name = "Decor"
	root.add_child(decor)
	SceneKit.place_all(decor, PigeonFlock.without_pigeons(street.placements), props)
	# Halos et lumières des lampadaires la nuit (vraies lumières avec le rendu avancé).
	root.add_child(StreetLighting.create(street.placements,
			RenderingServer.get_current_rendering_method() != "gl_compatibility"))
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
	# Place pavée et allées, à peine au-dessus de l'herbe.
	for area: StreetDef.Area in street.areas:
		var center: Vector2 = area.rect.get_center()
		SceneKit.surface_block(ground, Vector3(area.rect.size.x, 0.04, area.rect.size.y),
				Vector3(center.x, 0.02, center.y), area.surface, Color.WHITE, false)
	# La chaussée continue jusqu'aux immeubles qui ferment les deux bouts.
	var length: float = visual_road_length(street)
	SceneKit.surface_block(ground, Vector3(length, 0.02, street.road_width), Vector3(0, 0.01, 0),
			&"asphalt", ASPHALT_TINT, false)
	var walk_z: float = (street.road_width + street.sidewalk_width) * 0.5
	for side: float in [-1.0, 1.0]:
		SceneKit.surface_block(ground, Vector3(length, 0.05, street.sidewalk_width - CURB_WIDTH),
				Vector3(0, 0.025, side * (walk_z + CURB_WIDTH * 0.5)), &"pavement")
		SceneKit.surface_block(ground, Vector3(length, 0.07, CURB_WIDTH),
				Vector3(0, 0.035, side * (street.road_width * 0.5 + CURB_WIDTH * 0.5)), &"concrete", CURB_TINT)
	# Lignes de rive continues, à quelques dizaines de centimètres des bordures.
	for side: float in [-1.0, 1.0]:
		SceneKit.block(ground, Vector3(length, 0.022, EDGE_LINE_WIDTH),
				Vector3(0, 0.018, side * (street.road_width * 0.5 - EDGE_LINE_INSET)), LINE_COLOR, false, 0.0)
	_dashes(ground, length)


## Pointillés du milieu de la route : une seule MultiMesh pour toute la rue.
static func _dashes(ground: Node3D, length: float) -> void:
	var step: float = DASH_LENGTH + DASH_GAP
	var line: MultiMesh = MultiMesh.new()
	line.transform_format = MultiMesh.TRANSFORM_3D
	line.mesh = MeshCache.mesh(&"box", Vector3(DASH_LENGTH, 0.025, 0.18))
	line.instance_count = ceili((length - DASH_GAP - DASH_LENGTH) / step)
	for index: int in line.instance_count:
		var x: float = -length * 0.5 + DASH_GAP + step * float(index) + DASH_LENGTH * 0.5
		line.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, 0.02, 0)))
	var dashes: MultiMeshInstance3D = MultiMeshInstance3D.new()
	dashes.name = "Dashes"
	dashes.multimesh = line
	dashes.material_override = MeshCache.material(LINE_COLOR, 0.2)
	ground.add_child(dashes)


## Longueur dessinée de la chaussée : jusqu'au trottoir des immeubles du bout.
static func visual_road_length(street: StreetDef) -> float:
	return street.ground_size.x - 2.0 * (SkylineBuilder.END_INSET + street.sidewalk_width)


static func _bounds(root: Node3D, street: StreetDef, props: PropCatalog) -> void:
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
	# Murets de pierre surmontés d'une grille le long des limites : on voit
	# pourquoi on ne passe pas, comme au bord d'un square. Aux deux bouts, la
	# rue continue derrière des blocs de chantier en travers de la chaussée.
	var corridor: float = street.road_width * 0.5 + street.sidewalk_width
	var fence: FenceBatch = FenceBatch.new()
	for z: float in [rect.position.y - 0.5, rect.end.y + 0.5]:
		fence.add_run(Vector3(rect.position.x - 1.0, 0, z), Vector3(rect.end.x + 1.0, 0, z))
	var barriers: Array[Transform3D] = []
	for x: float in [rect.position.x - 0.5, rect.end.x + 0.5]:
		fence.add_run(Vector3(x, 0, rect.position.y - 0.5), Vector3(x, 0, -corridor))
		fence.add_run(Vector3(x, 0, corridor), Vector3(x, 0, rect.end.y + 0.5))
		var z: float = -corridor + 1.0
		while z < corridor:
			barriers.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 0.0, z)))
			z += 2.1
	fence.build(root)
	var barrier: PropDef = props.find(BARRIER) if props != null else null
	if barrier != null:
		root.add_child(PropBuilder.build_row(barrier, Color(0, 0, 0, 0), barriers, false))
