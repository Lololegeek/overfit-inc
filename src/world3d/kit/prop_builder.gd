class_name PropBuilder
extends RefCounted
## Construit un décor 3D à partir de sa définition : un nœud par pièce, et une
## boîte de collision autour du tout si le décor est solide.


static func build(prop: PropDef, tint: Color = Color(0, 0, 0, 0), with_collision: bool = true) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = String(prop.id).to_pascal_case()
	var paint: Color = tint if tint.a > 0.0 else prop.paint_color
	if prop.has_model():
		_add_model(root, prop, paint)
	else:
		_add_parts(root, prop, paint)
	if prop.solid and with_collision:
		root.add_child(collision_for(prop.bounds()))
	if not prop.sound.is_empty():
		var loop: LoopingSound = LoopingSound.create(prop.sound, true, prop.sound_volume, prop.sound_reach)
		loop.position = Vector3(0, 0.8, 0)
		root.add_child(loop)
	return root


static func _add_model(root: Node3D, prop: PropDef, paint: Color) -> void:
	var pieces: Array = ModelCache.pieces(prop.model_path)
	for index: int in pieces.size():
		var piece: ModelCache.Piece = pieces[index]
		var mesh_instance: MeshInstance3D = MeshInstance3D.new()
		mesh_instance.name = "Piece%d" % index
		mesh_instance.mesh = piece.mesh
		mesh_instance.transform = piece.transform
		for surface: int in piece.paint_surfaces:
			mesh_instance.set_surface_override_material(surface,
					ModelCache.painted(piece.mesh.surface_get_material(surface), paint, prop.gloss))
		_set_culling(mesh_instance, prop, piece.mesh.get_aabb().size.length() < 0.4)
		root.add_child(mesh_instance)


static func _set_culling(instance: GeometryInstance3D, prop: PropDef, small: bool) -> void:
	if small:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if prop.cull_distance > 0.0:
		instance.visibility_range_end = prop.cull_distance


static func _add_parts(root: Node3D, prop: PropDef, paint: Color) -> void:
	for index: int in prop.parts.size():
		var part: PropPart = prop.parts[index]
		var mesh_instance: MeshInstance3D = MeshInstance3D.new()
		mesh_instance.name = "Part%d" % index
		mesh_instance.mesh = MeshCache.part(part.shape, part.size)
		mesh_instance.material_override = MeshCache.material(paint if part.paint else part.color, part.emission)
		mesh_instance.position = part.position
		mesh_instance.rotation_degrees = part.rotation_degrees
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				if part.emission > 0.0 or part.size.length() < 0.25 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if prop.cull_distance > 0.0:
			mesh_instance.visibility_range_end = prop.cull_distance
		root.add_child(mesh_instance)


## Construit une rangée de copies du même décor (baies, lampadaires) : une
## seule MultiMesh par pièce au lieu d'un nœud par copie, soit quelques appels
## de dessin pour toute une allée, ce qui compte beaucoup sur téléphone.
static func build_row(prop: PropDef, tint: Color, placements: Array[Transform3D], with_collision: bool = true) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "%sRow" % String(prop.id).to_pascal_case()
	var paint: Color = tint if tint.a > 0.0 else prop.paint_color
	if prop.has_model():
		_add_model_row(root, prop, paint, placements)
	else:
		_add_part_rows(root, prop, paint, placements)
	if prop.solid and with_collision:
		root.add_child(_row_collision(prop, placements))
	return root


## Dessine `node` (et tout ce qu'il contient) seulement entre `begin` et `end`
## mètres de la caméra (0 : sans limite).
static func set_draw_range(node: Node, begin: float, end: float) -> void:
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		var geometry: GeometryInstance3D = child as GeometryInstance3D
		geometry.visibility_range_begin = begin
		if end > 0.0:
			geometry.visibility_range_end = end


static func _add_model_row(root: Node3D, prop: PropDef, paint: Color, placements: Array[Transform3D]) -> void:
	var pieces: Array = ModelCache.pieces(prop.model_path)
	for index: int in pieces.size():
		var piece: ModelCache.Piece = pieces[index]
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		var several: bool = piece.mesh.get_surface_count() > 1
		multimesh.mesh = ModelCache.painted_mesh(piece, paint, prop.gloss) \
				if several and not piece.paint_surfaces.is_empty() else piece.mesh
		multimesh.instance_count = placements.size()
		for copy: int in placements.size():
			multimesh.set_instance_transform(copy, placements[copy] * piece.transform)
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.name = "Piece%d" % index
		instance.multimesh = multimesh
		if piece.paint_surfaces.size() == 1 and piece.mesh.get_surface_count() == 1:
			instance.material_override = ModelCache.painted(piece.mesh.surface_get_material(0), paint, prop.gloss)
		_set_culling(instance, prop, piece.mesh.get_aabb().size.length() < 0.4)
		root.add_child(instance)


static func _add_part_rows(root: Node3D, prop: PropDef, paint: Color, placements: Array[Transform3D]) -> void:
	for index: int in prop.parts.size():
		var part: PropPart = prop.parts[index]
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = MeshCache.part(part.shape, part.size)
		multimesh.instance_count = placements.size()
		var local: Transform3D = Transform3D(Basis.from_euler(part.rotation_degrees * (PI / 180.0)), part.position)
		for copy: int in placements.size():
			multimesh.set_instance_transform(copy, placements[copy] * local)
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.name = "Part%d" % index
		instance.multimesh = multimesh
		instance.material_override = MeshCache.material(paint if part.paint else part.color, part.emission)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				if part.emission > 0.0 or part.size.length() < 0.25 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(instance)


static func _row_collision(prop: PropDef, placements: Array[Transform3D]) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Collision"
	var box: AABB = prop.bounds()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = box.size
	for copy: int in placements.size():
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = box_shape
		shape.transform = placements[copy] * Transform3D(Basis.IDENTITY, box.get_center())
		body.add_child(shape)
	return body


static func collision_for(box: AABB) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Collision"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = box.size
	shape.shape = box_shape
	shape.position = box.get_center()
	body.add_child(shape)
	return body
