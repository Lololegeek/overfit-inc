class_name PropBuilder
extends RefCounted
## Construit un décor 3D à partir de sa définition : un nœud par pièce, et une
## boîte de collision autour du tout si le décor est solide.


static func build(prop: PropDef, tint: Color = Color(0, 0, 0, 0), with_collision: bool = true) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = String(prop.id).to_pascal_case()
	var paint: Color = tint if tint.a > 0.0 else prop.paint_color
	for index: int in prop.parts.size():
		var part: PropPart = prop.parts[index]
		var mesh_instance: MeshInstance3D = MeshInstance3D.new()
		mesh_instance.name = "Part%d" % index
		mesh_instance.mesh = MeshCache.mesh(part.shape, part.size)
		mesh_instance.material_override = MeshCache.material(paint if part.paint else part.color, part.emission)
		mesh_instance.position = part.position
		mesh_instance.rotation_degrees = part.rotation_degrees
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
				if part.emission > 0.0 or part.size.length() < 0.25 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if prop.cull_distance > 0.0:
			mesh_instance.visibility_range_end = prop.cull_distance
		root.add_child(mesh_instance)
	if prop.solid and with_collision:
		root.add_child(collision_for(prop.bounds()))
	return root


## Construit une rangée de copies du même décor (baies, lampadaires) : une
## seule MultiMesh par pièce au lieu d'un nœud par copie, soit quelques appels
## de dessin pour toute une allée, ce qui compte beaucoup sur téléphone.
static func build_row(prop: PropDef, tint: Color, placements: Array[Transform3D], with_collision: bool = true) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "%sRow" % String(prop.id).to_pascal_case()
	var paint: Color = tint if tint.a > 0.0 else prop.paint_color
	for index: int in prop.parts.size():
		var part: PropPart = prop.parts[index]
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = MeshCache.mesh(part.shape, part.size)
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
	if prop.solid and with_collision:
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
		root.add_child(body)
	return root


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
