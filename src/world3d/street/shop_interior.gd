class_name ShopInterior
extends RefCounted
## Intérieur d'une boutique de la rue, au rez-de-chaussée : sol, murs et
## soubassement propres à la boutique, comptoir en bois face à la porte (on y
## parle au vendeur, ce qui ouvre la boutique), caisse, rayons garnis et néons.

const COUNTER_ACTION: StringName = &"open_shop"
const COUNTER_PROMPT: String = "Parler au vendeur"
const LIGHT_COLOR: Color = Color(1.0, 0.93, 0.82)
const LINING: float = 0.02
const KIT_SKIN: float = 0.03
## Comptoir, dans le repère du mur du fond, et hauteur de son plateau.
const COUNTER_AT: Vector3 = Vector3(-0.6, 0, 2.4)
const COUNTER_TOP: float = 1.09


static func build(root: Node3D, building: BuildingDef, layout: FacadeLayout, props: PropCatalog,
		people: PeopleCatalog = null) -> void:
	var interior: Node3D = Node3D.new()
	interior.name = "Interior"
	root.add_child(interior)
	# En kit, l'intérieur s'étend jusqu'aux modules de façade (murs invisibles).
	var skin: float = KIT_SKIN if layout.kit else FacadeLayout.WALL
	var inner: Vector2 = Vector2(building.size.x, building.size.z) - Vector2.ONE * skin * 2.0
	var ceiling: float = layout.ground_ceiling()
	var back: float = -inner.y * 0.5
	_lining(interior, inner, ceiling, layout, building)
	var counter_at: Vector3 = COUNTER_AT + Vector3(0, 0, back)
	_place(interior, props, &"counter", counter_at, 0.0)
	_place(interior, props, &"cash_register", counter_at + Vector3(0.45, COUNTER_TOP, -0.05), 90.0)
	_furnish(interior, building, props, inner, back)
	var staff: Node3D = Node3D.new()
	staff.name = "People"
	staff.position = Vector3(0, 0, back)
	interior.add_child(staff)
	PersonBuilder.place_all(staff, building.people, people)
	var counter: Interactable = SceneKit.interactable(COUNTER_ACTION, COUNTER_PROMPT,
			counter_at + Vector3(0, 1.1, 0), Vector3(2.8, 1.4, 1.8))
	counter.name = "Vendor"
	counter.set_meta(BuildingBuilder.REF_META, building.ref)
	interior.add_child(counter)
	for z: float in [back + 2.0, back + inner.y * 0.65]:
		_place(interior, props, &"ceiling_lamp", Vector3(0, ceiling - 0.05, z), 0.0)
	var light: OmniLight3D = OmniLight3D.new()
	light.name = "ShopLight"
	light.position = Vector3(0, ceiling - 0.4, 0)
	light.light_color = LIGHT_COLOR
	light.light_energy = 1.6
	light.omni_range = maxf(inner.x, inner.y) * 0.9
	light.distance_fade_enabled = true
	light.distance_fade_begin = 35.0
	light.distance_fade_length = 10.0
	interior.add_child(light)


## Murs intérieurs peints, posés juste devant la maçonnerie (la façade, percée
## de la vitrine et de la porte, garde ses trous).
static func _lining(parent: Node3D, inner: Vector2, ceiling: float, layout: FacadeLayout, building: BuildingDef) -> void:
	var style: InteriorStyle = building.inside
	var paint: Color = style.wall_tint(building.accent)
	var half: Vector2 = inner * 0.5
	var skin: float = LINING
	SceneKit.surface_block(parent, Vector3(inner.x, ceiling, skin), Vector3(0, ceiling * 0.5, -half.y + skin * 0.5),
			style.wall, paint, false)
	for side: float in [-1.0, 1.0]:
		SceneKit.surface_block(parent, Vector3(skin, ceiling, inner.y - skin * 2.0),
				Vector3(side * (half.x - skin * 0.5), ceiling * 0.5, 0), style.wall, paint, false)
	if style.has_wainscot():
		_wainscot(parent, inner, style.wainscot)
	var front_wall: Node3D = Node3D.new()
	front_wall.name = "FrontLining"
	front_wall.position = Vector3(0, 0, half.y)
	parent.add_child(front_wall)
	for piece: Rect2 in WallBuilder.pieces(inner.x, ceiling, layout.see_through()):
		SceneKit.surface_block(front_wall, Vector3(piece.size.x, piece.size.y, skin),
				Vector3(piece.get_center().x, piece.get_center().y, -skin * 0.5), style.wall, paint, false)


## Soubassement (lambris, carrelage) sur le mur du fond et les côtés, devant
## le revêtement des murs ; la façade vitrée n'en a pas.
static func _wainscot(parent: Node3D, inner: Vector2, kind: StringName) -> void:
	var half: Vector2 = inner * 0.5
	var height: float = InteriorStyle.WAINSCOT_HEIGHT
	var depth: float = LINING
	var inset: float = LINING + depth * 0.5
	SceneKit.surface_block(parent, Vector3(inner.x - LINING * 2.0, height, depth),
			Vector3(0, height * 0.5, -half.y + inset), kind, Color.WHITE, false)
	for side: float in [-1.0, 1.0]:
		SceneKit.surface_block(parent, Vector3(depth, height, inner.y - (LINING + depth) * 2.0),
				Vector3(side * (half.x - inset), height * 0.5, 0), kind, Color.WHITE, false)


## Mobilier propre à la boutique (street.json), posé depuis le mur du fond ;
## à défaut, des étagères de marchandises.
static func _furnish(parent: Node3D, building: BuildingDef, props: PropCatalog, inner: Vector2, back: float) -> void:
	if building.interior.is_empty():
		_place(parent, props, &"shelf_goods", Vector3(-0.8, 0, back + 0.3), 0.0)
		_place(parent, props, &"shelf_goods", Vector3(-inner.x * 0.5 + 0.3, 0, back + 3.6), 90.0)
		_place(parent, props, &"cardboard_box", Vector3(inner.x * 0.5 - 0.6, 0, back + 0.6), 15.0)
		return
	var furniture: Node3D = Node3D.new()
	furniture.name = "Furniture"
	furniture.position = Vector3(0, 0, back)
	parent.add_child(furniture)
	SceneKit.place_all(furniture, building.interior, props)


static func _place(parent: Node3D, props: PropCatalog, prop_id: StringName, at: Vector3, yaw: float,
		tint: Color = Color(0, 0, 0, 0)) -> void:
	var prop: PropDef = props.find(prop_id)
	if prop == null:
		return
	var node: Node3D = PropBuilder.build(prop, tint)
	node.position = at
	node.rotation_degrees.y = yaw
	parent.add_child(node, true)
