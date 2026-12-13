class_name BuildingBuilder
extends RefCounted
## Construit un bâtiment de la rue d'après son plan (FacadeLayout) : quatre murs
## texturés percés de la porte et des vitrines, dalles, toit, fenêtres et
## vitrines en modèles 3D, store, corniche, enseigne et porte. Les boutiques
## sont ouvertes : on y entre à pied jusqu'au comptoir (ShopInterior).

const REF_META: StringName = &"ref"
const DOOR_ACTIONS: Dictionary[StringName, StringName] = {
	&"garage": &"enter_garage",
	&"site": &"enter_site",
}
const SIGN_BOARD_COLOR: Color = Color(0.09, 0.09, 0.1)
const CLOSED_DOOR_COLOR: Color = Color(0.1, 0.12, 0.14)
const SLAB_SURFACE: StringName = &"concrete"


static func build(building: BuildingDef, props: PropCatalog) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Building_%s" % building.id
	root.position = building.position
	root.rotation_degrees.y = building.rotation_y
	var layout: FacadeLayout = FacadeLayout.plan(building)
	_shell(root, building, layout)
	_elements(root, building, layout, props)
	_doors(root, building, layout)
	_signs(root, building, layout)
	if building.kind == &"shop":
		ShopInterior.build(root, building, layout, props)
	return root


static func _shell(root: Node3D, building: BuildingDef, layout: FacadeLayout) -> void:
	var shell: Node3D = Node3D.new()
	shell.name = "Shell"
	root.add_child(shell)
	var tint: Color = building.wall_tint()
	for wall: FacadeLayout.Wall in layout.walls:
		WallBuilder.build(shell, wall.width, wall.height, FacadeLayout.WALL, wall.openings, wall.placement,
				building.facade, tint)
	var inner: Vector3 = Vector3(building.size.x - FacadeLayout.WALL * 2.0, 0.3, building.size.z - FacadeLayout.WALL * 2.0)
	# Toit derrière un petit acrotère, et plafond du rez-de-chaussée.
	SceneKit.surface_block(shell, inner, Vector3(0, building.size.y - 0.45, 0), SLAB_SURFACE)
	if layout.floors() > 1:
		SceneKit.surface_block(shell, inner, Vector3(0, layout.ground_ceiling() + 0.15, 0), &"painted_plaster")
	if layout.has_open_door():
		SceneKit.surface_block(shell, Vector3(inner.x, 0.06, inner.z), Vector3(0, 0.03, 0), &"floor_tiles",
				Color.WHITE, false)


## Fenêtres, vitrines, encadrements, stores et corniche : une rangée MultiMesh
## par sorte d'élément.
static func _elements(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog) -> void:
	var groups: Dictionary[StringName, Array] = {}
	for element: FacadeLayout.Element in layout.elements:
		if not groups.has(element.prop):
			groups[element.prop] = []
		groups[element.prop].append(element.placement)
	for prop_id: StringName in groups:
		var prop: PropDef = props.find(prop_id)
		if prop == null:
			continue
		var placements: Array[Transform3D] = []
		placements.assign(groups[prop_id])
		var tint: Color = building.accent if prop_id == &"awning" else Color(0, 0, 0, 0)
		root.add_child(PropBuilder.build_row(prop, tint, placements, false), true)


static func _doors(root: Node3D, building: BuildingDef, layout: FacadeLayout) -> void:
	var front: float = building.size.z * 0.5
	if layout.garage_door.has_area():
		var opening: Rect2 = layout.garage_door
		SceneKit.surface_block(root, Vector3(opening.size.x, opening.size.y, 0.08),
				Vector3(opening.get_center().x, opening.get_center().y, front + 0.04), &"shutter", Color.WHITE, false)
		SceneKit.block(root, Vector3(opening.size.x + 0.3, 0.25, 0.25),
				Vector3(opening.get_center().x, opening.end.y + 0.12, front + 0.12), Color(0.2, 0.21, 0.23), false)
		SceneKit.block(root, Vector3(0.9, 0.06, 0.06), Vector3(0, opening.end.y + 0.35, front + 0.25),
				building.accent, false, 3.0)
	if layout.door.has_area() and not layout.has_open_door():
		# Vantail fermé en retrait dans la baie : on entre par l'action « Entrer ».
		SceneKit.block(root, Vector3(layout.door.size.x - 0.2, layout.door.size.y - 0.1, 0.06),
				Vector3(layout.door.get_center().x, layout.door.size.y * 0.5, front - 0.15), CLOSED_DOOR_COLOR)
	if DOOR_ACTIONS.has(building.kind):
		var opening: Rect2 = layout.garage_door if layout.garage_door.has_area() else layout.door
		var area: Interactable = SceneKit.interactable(DOOR_ACTIONS[building.kind], "Entrer",
				Vector3(opening.get_center().x, 1.2, front + 0.3), Vector3(opening.size.x, 2.4, 0.6))
		area.name = "Door"
		area.set_meta(REF_META, building.ref)
		root.add_child(area)


static func _signs(root: Node3D, building: BuildingDef, layout: FacadeLayout) -> void:
	var front: float = building.size.z * 0.5
	var height: float = layout.sign_height()
	if not building.sign_text.is_empty():
		var board_width: float = building.size.x - 1.0
		SceneKit.block(root, Vector3(board_width, 0.62, 0.08), Vector3(0, height, front + 0.05), SIGN_BOARD_COLOR, false)
		var sign_def: SignDef = SignDef.new()
		sign_def.text = building.sign_text
		sign_def.position = Vector3(0, height, front + 0.1)
		sign_def.font_size = 64
		sign_def.color = building.accent.lightened(0.35)
		var label: Label3D = SceneKit.sign_label(sign_def)
		label.width = (board_width - 0.3) / SceneKit.SIGN_PIXEL_SIZE
		label.outline_size = 0
		root.add_child(label, true)
	if building.kind == &"site":
		var status: SignDef = SignDef.new()
		status.text = ""
		status.position = Vector3(layout.door.get_center().x, FacadeLayout.DOOR_SIZE.y + 0.28, front + 0.92)
		status.font_size = 52
		status.color = Color(1.0, 0.85, 0.3)
		var label: Label3D = SceneKit.sign_label(status)
		label.name = "Status"
		root.add_child(label)
