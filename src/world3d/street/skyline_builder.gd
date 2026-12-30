class_name SkylineBuilder
extends RefCounted
## Construit les immeubles du fond de la rue à partir de SkylinePlan : un bloc
## texturé par immeuble et par rez-de-chaussée, puis trois MultiMesh pour tous
## les détails (bandeaux, corniches, volets, balcons, cheminées ; encadrements ;
## vitres qui s'allument la nuit). Peu d'appels de dessin, ce qui compte sur
## téléphone, pour une silhouette de vraie ville.

const DISTANCE: float = 22.0
## Les bouts de la rue sont fermés par des immeubles en travers, au bord du sol.
const END_INSET: float = 2.0
## Les immeubles qui ferment la vue, derrière la chaussée qui continue.
const CLOSER_DISTANCE: float = 26.0
## Recul des immeubles mitoyens derrière la façade de leurs voisins.
const INFILL_SETBACK: float = 0.15
const FRAME_COLOR: Color = Color(0.92, 0.9, 0.85)


## Une rangée d'immeubles placée dans la scène (repère de rangée → monde).
class Row:
	var placement: Transform3D
	var buildings: Array[SkylinePlan.Building]
	## Immeubles mitoyens de la rue (solides), pas ceux du fond.
	var is_infill: bool = false


static func build(parent: Node3D, bounds: Rect2, ground_size: Vector2, road_width: float,
		street_buildings: Array[BuildingDef] = [], shops: Array[InfillShopDef] = [],
		props: PropCatalog = null) -> Node3D:
	var skyline: Node3D = Node3D.new()
	skyline.name = "Skyline"
	parent.add_child(skyline)
	var rows: Array[Row] = plan_rows(bounds, ground_size, road_width)
	rows.append_array(infill_rows(street_buildings))
	_infill_collisions(skyline, rows)
	var bodies: Dictionary[StringName, BoxBatch] = {}
	var details: Array[Array] = []
	var frames: Array[Transform3D] = []
	var panes: Array[Array] = []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 0x5C7
	var opened: int = 0
	for row: Row in rows:
		var has_shop: bool = row.is_infill and props != null and not shops.is_empty()
		for building: SkylinePlan.Building in row.buildings:
			_body(bodies, details, row.placement, building, has_shop)
			_details(details, row.placement, building, rng)
			if has_shop:
				InfillShopfronts.build(skyline, row.placement, building, shops[opened % shops.size()], props,
						opened % 2 == 0)
				opened += 1
			elif not building.is_tower:
				ShopfrontKit.add(details, panes, row.placement, building, rng)
			for window: Vector3 in SkylinePlan.windows(building):
				_window(frames, panes, details, row.placement, building, window, rng)
	for kind: StringName in bodies:
		var instance: MeshInstance3D = MeshInstance3D.new()
		instance.name = "Bodies_%s" % kind
		instance.mesh = bodies[kind].commit()
		instance.material_override = SurfaceLibrary.vertex_tinted(kind)
		skyline.add_child(instance)
	skyline.add_child(colored_multimesh("Details", details))
	skyline.add_child(_frame_multimesh(frames))
	skyline.add_child(_pane_multimesh(panes))
	return skyline


## Immeubles mitoyens dans les trous entre les bâtiments de la rue, façade
## alignée sur celle de leurs voisins.
static func infill_rows(street_buildings: Array[BuildingDef]) -> Array[Row]:
	var rows: Array[Row] = []
	for side: int in 2:
		var spans: Array[Vector2] = []
		var front: float = INF
		for building: BuildingDef in street_buildings:
			var north: bool = building.position.z < 0.0
			if north != (side == 0):
				continue
			spans.append(Vector2(building.position.x - building.size.x * 0.5, building.position.x + building.size.x * 0.5))
			var face: float = absf(building.position.z) - building.size.z * 0.5
			front = minf(front, face)
		if spans.size() < 2:
			continue
		var row: Row = Row.new()
		row.is_infill = true
		var holes: Array[Vector2] = SkylinePlan.gaps(spans)
		if side == 0:
			row.placement = Transform3D(Basis.IDENTITY, Vector3(0, 0, -front - INFILL_SETBACK))
		else:
			row.placement = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, front + INFILL_SETBACK))
			var mirrored: Array[Vector2] = []
			for hole: Vector2 in holes:
				mirrored.append(Vector2(-hole.y, -hole.x))
			holes = mirrored
		row.buildings = SkylinePlan.infill(holes, 0x1F11 + side)
		rows.append(row)
	return rows


## Les immeubles mitoyens sont au bord du trottoir : on ne doit pas les traverser.
static func _infill_collisions(parent: Node3D, rows: Array[Row]) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "InfillCollision"
	for row: Row in rows:
		if not row.is_infill:
			continue
		for building: SkylinePlan.Building in row.buildings:
			var shape: CollisionShape3D = CollisionShape3D.new()
			var box: BoxShape3D = BoxShape3D.new()
			# La devanture avance un peu sur le trottoir.
			var depth: float = SkylinePlan.DEPTH + InfillShopfronts.OUTSET
			box.size = Vector3(building.width, building.height(), depth)
			shape.shape = box
			shape.transform = row.placement * Transform3D(Basis.IDENTITY,
					Vector3(building.x, building.height() * 0.5, InfillShopfronts.OUTSET - depth * 0.5))
			body.add_child(shape)
	parent.add_child(body)


## Les rangées : une derrière chaque trottoir, et une en travers de chaque bout
## de la rue, de part et d'autre de la chaussée qui continue.
static func plan_rows(bounds: Rect2, ground_size: Vector2, road_width: float) -> Array[Row]:
	var rows: Array[Row] = []
	var half_ground: float = ground_size.x * 0.5
	var from_x: float = -half_ground + END_INSET
	var to_x: float = half_ground - END_INSET
	for side: int in 2:
		var row: Row = Row.new()
		var z: float = bounds.position.y - DISTANCE if side == 0 else bounds.end.y + DISTANCE
		# La façade regarde la rue.
		var basis: Basis = Basis.IDENTITY if side == 0 else Basis(Vector3.UP, PI)
		row.placement = Transform3D(basis, Vector3(0.0, 0.0, z))
		row.buildings = SkylinePlan.row(from_x, to_x, 0x0F17 + side) if side == 0 \
				else SkylinePlan.row(-to_x, -from_x, 0x0F17 + side)
		rows.append(row)
	for end: int in 2:
		var x: float = -half_ground + END_INSET if end == 0 else half_ground - END_INSET
		# Façade tournée vers la rue (vers le centre).
		var basis: Basis = Basis(Vector3.UP, PI * 0.5) if end == 0 else Basis(Vector3.UP, -PI * 0.5)
		for half: int in 2:
			var row: Row = Row.new()
			row.placement = Transform3D(basis, Vector3(x, 0.0, 0.0))
			var near: float = road_width * 0.5 + 6.0
			var far: float = bounds.size.y * 0.5 + DISTANCE + 20.0
			# Repère de rangée tourné de 90° : son x suit l'axe z du monde.
			var flip: float = 1.0 if end == 0 else -1.0
			var lo: float = near if half == 0 else -far
			var hi: float = far if half == 0 else -near
			row.buildings = SkylinePlan.row(minf(lo * flip, hi * flip), maxf(lo * flip, hi * flip), 0x0E1D + end * 2 + half)
			rows.append(row)
		# Plus loin, en travers de la chaussée qui continue : la rue tourne et
		# on ne voit plus le vide au bout.
		var closer: Row = Row.new()
		var back: float = x - CLOSER_DISTANCE if end == 0 else x + CLOSER_DISTANCE
		closer.placement = Transform3D(basis, Vector3(back, 0.0, 0.0))
		var span: float = road_width * 0.5 + 16.0
		closer.buildings = SkylinePlan.row(-span, span, 0x0C10 + end)
		rows.append(closer)
	return rows


static func _body(bodies: Dictionary[StringName, BoxBatch], details: Array[Array], placement: Transform3D,
		building: SkylinePlan.Building, has_shop: bool) -> void:
	var height: float = building.height()
	if not bodies.has(building.surface):
		bodies[building.surface] = BoxBatch.new()
	bodies[building.surface].add(placement * Transform3D(Basis.IDENTITY,
			Vector3(building.x, height * 0.5, -SkylinePlan.DEPTH * 0.5)),
			Vector3(building.width, height, SkylinePlan.DEPTH), building.tint)
	if has_shop:
		for box: Array in InfillShopfronts.surround(building):
			_box(details, placement, box[0], box[1], SkylinePlan.STONE.darkened(box[2]))
	elif not building.is_tower:
		# Rez-de-chaussée en pierre, un peu en saillie.
		_box(details, placement, Vector3(building.x, SkylinePlan.GROUND_FLOOR * 0.5, 0.15),
				Vector3(building.width, SkylinePlan.GROUND_FLOOR, 0.3), SkylinePlan.STONE)


## Bandeaux d'étage, corniche, devantures, toits, cheminées et volets.
static func _details(details: Array[Array], placement: Transform3D, building: SkylinePlan.Building,
		rng: RandomNumberGenerator) -> void:
	var height: float = building.height()
	var width: float = building.width
	var x: float = building.x
	if building.is_tower:
		_box(details, placement, Vector3(x, height + 0.4, -SkylinePlan.DEPTH * 0.5), Vector3(width + 0.4, 0.8, SkylinePlan.DEPTH + 0.4), Color(0.5, 0.52, 0.55))
		_box(details, placement, Vector3(x + width * 0.2, height + 2.0, -6.0), Vector3(4.0, 2.4, 3.0), Color(0.6, 0.6, 0.6))
		return
	for level: int in building.floors:
		var y: float = SkylinePlan.GROUND_FLOOR + level * SkylinePlan.FLOOR
		_box(details, placement, Vector3(x, y, 0.06), Vector3(width, 0.16, 0.14), building.tint.darkened(0.12))
	# Corniche, puis toit en zinc (mansarde) ou garde-corps de toit-terrasse.
	_box(details, placement, Vector3(x, height + 0.15, 0.0), Vector3(width + 0.3, 0.3, 0.5), building.tint.darkened(0.18))
	if building.has_mansard:
		_box(details, placement, Vector3(x, height + 1.2, -SkylinePlan.DEPTH * 0.5), Vector3(width - 0.2, 1.8, SkylinePlan.DEPTH - 1.6), SkylinePlan.ZINC)
		var dormers: int = building.window_columns()
		for column: int in dormers:
			var offset: float = (float(column) - float(dormers - 1) * 0.5) * SkylinePlan.WINDOW_STEP
			_box(details, placement, Vector3(x + offset, height + 1.3, -0.75), Vector3(1.0, 1.2, 0.5), SkylinePlan.ZINC.lightened(0.1))
	else:
		_box(details, placement, Vector3(x, height + 0.55, -0.15), Vector3(width, 0.5, 0.2), building.tint.darkened(0.1))
	var chimneys: int = rng.randi_range(1, 3)
	for index: int in chimneys:
		var cx: float = x + rng.randf_range(-width * 0.4, width * 0.4)
		# Posées sur le toit (ou dépassant de la mansarde), jamais en l'air.
		var base: float = height + (1.2 if building.has_mansard else 0.0)
		var tall: float = rng.randf_range(1.2, 2.0)
		_box(details, placement, Vector3(cx, base + tall * 0.5, -rng.randf_range(4.0, 10.0)), Vector3(0.7, tall, 0.9), Color(0.62, 0.38, 0.3))


static func _window(frames: Array[Transform3D], panes: Array[Array], details: Array[Array], placement: Transform3D,
		building: SkylinePlan.Building, window: Vector3, rng: RandomNumberGenerator) -> void:
	var size: Vector2 = SkylinePlan.WINDOW
	var center: Vector3 = window + Vector3(0.0, size.y * 0.5, 0.0)
	# Encadrement clair (un cadre plein derrière la vitre, qui dépasse autour).
	frames.append(placement * Transform3D(Basis.IDENTITY.scaled(Vector3(size.x + 0.24, size.y + 0.24, 0.08)), center + Vector3(0, 0, 0.04)))
	panes.append([placement * Transform3D(Basis.IDENTITY.scaled(Vector3(size.x, size.y, 0.04)), center + Vector3(0, 0, 0.07)),
			NightGlass.pane_color(rng)])
	# Petit bois au milieu, pour lire une fenêtre à deux battants.
	_box(details, placement, center + Vector3(0, 0, 0.1), Vector3(0.06, size.y, 0.03), FRAME_COLOR)
	_box(details, placement, window + Vector3(0, -0.05, 0.12), Vector3(size.x + 0.3, 0.08, 0.24), SkylinePlan.STONE)
	if building.has_shutters:
		for side: float in [-1.0, 1.0]:
			_box(details, placement, center + Vector3(side * (size.x * 0.5 + 0.33), 0, 0.09), Vector3(0.58, size.y + 0.05, 0.04), building.shutters)
	if building.has_balconies and window.y > SkylinePlan.GROUND_FLOOR + SkylinePlan.FLOOR:
		_box(details, placement, window + Vector3(0, -0.12, 0.35), Vector3(size.x + 0.5, 0.1, 0.6), SkylinePlan.STONE)
		_box(details, placement, window + Vector3(0, 0.4, 0.63), Vector3(size.x + 0.5, 0.9, 0.04), SkylinePlan.IRON)


static func _box(details: Array[Array], placement: Transform3D, center: Vector3, size: Vector3, color: Color) -> void:
	details.append([placement * Transform3D(Basis.IDENTITY.scaled(size), center), color])


## Un appel de dessin pour toutes ces pièces : [place et taille, couleur].
static func colored_multimesh(node_name: String, entries: Array[Array], shape: Mesh = null) -> MultiMeshInstance3D:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape if shape != null else MeshCache.mesh(&"box", Vector3.ONE)
	multimesh.instance_count = entries.size()
	for index: int in entries.size():
		multimesh.set_instance_transform(index, entries[index][0])
		multimesh.set_instance_color(index, entries[index][1])
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multimesh
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	instance.material_override = mat
	return instance


static func _frame_multimesh(frames: Array[Transform3D]) -> MultiMeshInstance3D:
	var entries: Array[Array] = []
	for frame: Transform3D in frames:
		entries.append([frame, FRAME_COLOR])
	var instance: MultiMeshInstance3D = colored_multimesh("Frames", entries)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


static func _pane_multimesh(panes: Array[Array]) -> MultiMeshInstance3D:
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = MeshCache.mesh(&"box", Vector3.ONE)
	multimesh.instance_count = panes.size()
	for index: int in panes.size():
		multimesh.set_instance_transform(index, panes[index][0])
		multimesh.set_instance_color(index, panes[index][1])
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = "Panes"
	instance.multimesh = multimesh
	instance.material_override = NightGlass.material()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance
