class_name SceneKit
extends RefCounted
## Petits outils de construction partagés par les pièces et la rue : poser des
## décors, des textes, des objets à viser, des murs avec collision.

const TALK_ACTION: StringName = &"talk"
const LINES_META: StringName = &"lines"
const SIGN_FONT: FontFile = preload("res://assets/fonts/InterDisplay-Black.otf")
const SIGN_PIXEL_SIZE: float = 0.004
## À partir de ce nombre de copies, une rangée passe en MultiMesh.
const ROW_MIN_COPIES: int = 3


static func place_all(parent: Node3D, placements: Array[Placement], props: PropCatalog) -> void:
	for placement: Placement in placements:
		var prop: PropDef = props.find(placement.prop_id)
		if prop == null:
			continue
		if placement.repeat_count >= ROW_MIN_COPIES and placement.scale == 1.0:
			var transforms: Array[Transform3D] = []
			var basis: Basis = Basis(Vector3.UP, deg_to_rad(placement.rotation_y))
			for at: Vector3 in placement.positions():
				transforms.append(Transform3D(basis, at))
			parent.add_child(PropBuilder.build_row(prop, placement.tint, transforms), true)
			continue
		for at: Vector3 in placement.positions():
			var node: Node3D = PropBuilder.build(prop, placement.tint)
			node.position = at
			node.rotation_degrees.y = placement.rotation_y
			if placement.scale != 1.0:
				node.scale = Vector3.ONE * placement.scale
			parent.add_child(node, true)


static func sign_label(sign_def: SignDef) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = sign_def.text
	label.font = SIGN_FONT
	label.font_size = sign_def.font_size
	label.pixel_size = SIGN_PIXEL_SIZE
	label.modulate = sign_def.color
	label.outline_size = maxi(4, roundi(sign_def.font_size * 0.1))
	label.outline_modulate = Color(0, 0, 0, 0.85)
	if sign_def.has_panel():
		# Lettrage peint sur la plaque : pas de contour.
		label.outline_size = 0
	label.position = sign_def.position
	label.rotation_degrees.y = sign_def.rotation_y
	label.width = 2400.0
	# Vu de derrière, le texte se lirait à l'envers.
	label.double_sided = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func add_signs(parent: Node3D, signs: Array[SignDef]) -> void:
	for sign_def: SignDef in signs:
		if sign_def.has_panel():
			parent.add_child(SignBoard.build(sign_def), true)
		parent.add_child(sign_label(sign_def), true)


static func interactable(action: StringName, prompt: String, position: Vector3, size: Vector3) -> Interactable:
	var area: Interactable = Interactable.new()
	area.action = action
	area.prompt = prompt
	area.position = position
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	area.add_child(shape)
	return area


static func add_talks(parent: Node3D, talks: Array[TalkDef]) -> void:
	for talk: TalkDef in talks:
		var area: Interactable = interactable(TALK_ACTION, talk.prompt, talk.position, talk.size)
		area.set_meta(LINES_META, talk.lines)
		parent.add_child(area, true)


## Boîte colorée, avec collision si `solid`.
static func block(parent: Node3D, size: Vector3, position: Vector3, color: Color, solid: bool = true,
		emission: float = 0.0) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	mesh_instance.mesh = MeshCache.mesh(&"box", size)
	mesh_instance.material_override = MeshCache.material(color, emission)
	mesh_instance.position = position
	parent.add_child(mesh_instance, true)
	if solid:
		var body: StaticBody3D = PropBuilder.collision_for(AABB(-size * 0.5, size))
		mesh_instance.add_child(body)
	return mesh_instance


## Bloc revêtu d'une surface texturée (SurfaceLibrary) : mur de briques,
## trottoir, route...
static func surface_block(parent: Node3D, size: Vector3, position: Vector3, kind: StringName,
		tint: Color = Color.WHITE, solid: bool = true) -> MeshInstance3D:
	var mesh_instance: MeshInstance3D = block(parent, size, position, tint, solid)
	mesh_instance.material_override = SurfaceLibrary.material(kind, tint)
	return mesh_instance
