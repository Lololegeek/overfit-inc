class_name BuildingBuilder
extends RefCounted
## Construit un bâtiment de la rue d'après son plan (FacadeLayout) : quatre murs
## texturés percés de la porte et des vitrines, dalles, toit, fenêtres et
## vitrines en modèles 3D, store, corniche, enseigne et porte. Les boutiques
## sont ouvertes : on y entre à pied jusqu'au comptoir (ShopInterior) ; le
## squat aussi, porte arrachée (SquatInterior), et le hall des locaux, dont la
## porte du fond mène aux bureaux (SiteLobby).

const REF_META: StringName = &"ref"
const DOOR_ACTIONS: Dictionary[StringName, StringName] = {
	&"garage": &"enter_garage",
	&"site": &"enter_site",
}
const PLASTER_MATERIAL: String = "Plaster"
## Avancée du bandeau des devantures du kit devant la façade.
const FASCIA_OUTSET: float = 0.22
const SIGN_BOARD_COLOR: Color = Color(0.09, 0.09, 0.1)
const CLOSED_DOOR_COLOR: Color = Color(0.1, 0.12, 0.14)
const SLAB_SURFACE: StringName = &"concrete"


static func build(building: BuildingDef, props: PropCatalog, people: PeopleCatalog = null) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Building_%s" % building.id
	root.position = building.position
	root.rotation_degrees.y = building.rotation_y
	var layout: FacadeLayout = FacadeLayout.plan(building)
	_shell(root, building, layout)
	_elements(root, building, layout, props)
	_doors(root, building, layout)
	_signs(root, building, layout, props)
	match building.kind:
		&"shop":
			ShopInterior.build(root, building, layout, props, people)
		&"squat":
			SquatInterior.build(root, building, layout, props, people)
		&"site":
			SiteLobby.build(root, building, layout, props, people)
	InteriorShell.limit_draw_distance(root.get_node_or_null("Interior"))
	return root


static func _shell(root: Node3D, building: BuildingDef, layout: FacadeLayout) -> void:
	var shell: Node3D = Node3D.new()
	shell.name = "Shell"
	root.add_child(shell)
	var tint: Color = building.wall_tint()
	for wall: FacadeLayout.Wall in layout.walls:
		# En kit, les modules habillent le mur : il ne reste que sa collision.
		WallBuilder.build(shell, wall.width, wall.height, FacadeLayout.WALL, wall.openings, wall.placement,
				building.facade, tint, not layout.kit)
	var skin: float = InteriorShell.KIT_SKIN if layout.kit else FacadeLayout.WALL
	var inner: Vector3 = Vector3(building.size.x - skin * 2.0, 0.3, building.size.z - skin * 2.0)
	# Toit derrière un petit acrotère, et plafond du rez-de-chaussée.
	SceneKit.surface_block(shell, inner, Vector3(0, layout.top() - 0.45, 0), SLAB_SURFACE)
	if layout.floors() > 1:
		_only_near(SceneKit.surface_block(shell, inner, Vector3(0, layout.ground_ceiling() + 0.15, 0), &"painted_plaster"))
	if layout.has_open_door():
		_only_near(SceneKit.surface_block(shell, Vector3(inner.x, 0.06, inner.z), Vector3(0, 0.03, 0), building.inside.ground,
				Color.WHITE, false))


## Plafond et sol du rez-de-chaussée : ils s'effacent avec le reste de l'intérieur.
static func _only_near(slab: MeshInstance3D) -> void:
	slab.visibility_range_end = InteriorShell.DRAW_DISTANCE
	slab.visibility_range_end_margin = InteriorShell.DRAW_MARGIN


## Fenêtres, vitrines, encadrements, stores et corniche : une rangée MultiMesh
## par sorte d'élément.
static func _elements(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog) -> void:
	var groups: Dictionary[StringName, Array] = {}
	for element: FacadeLayout.Element in layout.elements:
		var module: StringName = building.front.module(element.prop)
		if not groups.has(module):
			groups[module] = []
		groups[module].append(element.placement)
	for prop_id: StringName in groups:
		var prop: PropDef = props.find(prop_id)
		if prop == null:
			continue
		var placements: Array[Transform3D] = []
		placements.assign(groups[prop_id])
		var row: Node3D = PropBuilder.build_row(prop, _element_tint(building, prop_id), placements, false)
		_apply_facade(row, building)
		root.add_child(row, true)
		var far: PropDef = props.find(prop.far) if not prop.far.is_empty() else null
		if far != null:
			# De loin, la version simplifiée prend le relais.
			PropBuilder.set_draw_range(row, 0.0, prop.far_at)
			var far_row: Node3D = PropBuilder.build_row(far, Color(0, 0, 0, 0), placements, false)
			PropBuilder.set_draw_range(far_row, prop.far_at, far.cull_distance)
			root.add_child(far_row, true)


static func _element_tint(building: BuildingDef, prop_id: StringName) -> Color:
	if prop_id == &"awning":
		return building.accent
	if prop_id == &"fk_shopfront" or prop_id == &"fk_shopdoor":
		return building.accent.darkened(0.55)
	if prop_id.begins_with("front_"):
		return building.front.paint
	return Color(0, 0, 0, 0)


## Le crépi des modules du kit prend le revêtement du bâtiment (brique, enduit...).
static func _apply_facade(row: Node3D, building: BuildingDef) -> void:
	var facade: Material = SurfaceLibrary.material(building.facade, building.wall_tint())
	for child: Node in row.get_children():
		var instance: MultiMeshInstance3D = child as MultiMeshInstance3D
		if instance == null or instance.multimesh == null or instance.multimesh.mesh == null:
			continue
		var mesh: Mesh = instance.multimesh.mesh
		if mesh.get_surface_count() == 1 and mesh.surface_get_material(0) != null \
				and mesh.surface_get_material(0).resource_name == PLASTER_MATERIAL:
			instance.material_override = facade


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
	if layout.door.has_area() and not layout.has_open_door() and not layout.kit:
		# Vantail fermé en retrait dans la baie : on entre par l'action « Entrer ».
		SceneKit.block(root, Vector3(layout.door.size.x - 0.2, layout.door.size.y - 0.1, 0.06),
				Vector3(layout.door.get_center().x, layout.door.size.y * 0.5, front - 0.15), CLOSED_DOOR_COLOR)
	# Les locaux posent leur porte au fond du hall (SiteLobby).
	if DOOR_ACTIONS.has(building.kind) and not layout.has_open_door():
		var opening: Rect2 = layout.garage_door if layout.garage_door.has_area() else layout.door
		var area: Interactable = SceneKit.interactable(DOOR_ACTIONS[building.kind], "Entrer",
				Vector3(opening.get_center().x, 1.2, front + 0.3), Vector3(opening.size.x, 2.4, 0.6))
		area.name = "Door"
		area.set_meta(REF_META, building.ref)
		root.add_child(area)


static func _signs(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog) -> void:
	var front: float = building.size.z * 0.5
	var height: float = layout.sign_height()
	var front_items: Node3D = Node3D.new()
	front_items.name = "Front"
	front_items.position = Vector3(0, 0, front)
	root.add_child(front_items)
	SceneKit.place_all(front_items, building.front.items, props)
	if not building.front.sign_prop.is_empty():
		InteriorShell.place(front_items, props, building.front.sign_prop,
				Vector3(0, FacadeKitPlan.SHOPFRONT_HEIGHT, building.front.sign_outset()), 0.0)
	elif not building.sign_text.is_empty():
		var board_width: float = building.size.x - 1.0
		# En kit, l'enseigne est peinte sur le bandeau de la devanture.
		var on_fascia: bool = layout.kit and building.kind == &"shop"
		if on_fascia:
			front += FASCIA_OUTSET
		else:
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
	for tag: SignDef in building.tags:
		var graffiti: Label3D = SceneKit.sign_label(tag)
		graffiti.name = "Tag"
		graffiti.outline_size = 0
		graffiti.shaded = true
		root.add_child(graffiti, true)
	if building.kind == &"site":
		var status: SignDef = SignDef.new()
		status.text = ""
		status.position = Vector3(layout.door.get_center().x, FacadeLayout.DOOR_SIZE.y + 0.28, front + 0.92)
		status.font_size = 52
		status.color = Color(1.0, 0.85, 0.3)
		var label: Label3D = SceneKit.sign_label(status)
		label.name = "Status"
		root.add_child(label)
