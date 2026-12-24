class_name InteriorShell
extends RefCounted
## Habillage commun des rez-de-chaussée où l'on entre à pied (boutiques,
## squat) : revêtements des murs et soubassement, mobilier, personnages et
## lumières, posés dans le repère du mur du fond.

const LINING: float = 0.02
const KIT_SKIN: float = 0.03
## Plinthe et corniche : saillie et hauteur (m).
const SKIRTING: Vector2 = Vector2(0.03, 0.11)
const CORNICE: Vector2 = Vector2(0.07, 0.09)
const FRAME_RECESS: float = 0.08
const CEILING_COLOR: Color = Color(0.9, 0.89, 0.86)
## Lumière renvoyée par le sol et les murs, que le moteur ne calcule pas.
const CEILING_GLOW: float = 0.22
const SKIRTING_COLOR: Color = Color(0.2, 0.18, 0.17)
const CORNICE_COLOR: Color = Color(0.86, 0.84, 0.79)
## Au-delà, l'intérieur n'est plus dessiné : on ne le voit que de près, par
## la porte et les vitrines.
const DRAW_DISTANCE: float = 22.0
const DRAW_MARGIN: float = 2.0


## Surface libre au sol : en kit, l'intérieur s'étend jusqu'aux modules de
## façade (murs invisibles) ; sinon jusqu'à la maçonnerie.
static func inner_size(building: BuildingDef, layout: FacadeLayout) -> Vector2:
	var skin: float = KIT_SKIN if layout.kit else FacadeLayout.WALL
	return Vector2(building.size.x, building.size.z) - Vector2.ONE * skin * 2.0


## Murs intérieurs peints, posés juste devant la maçonnerie (la façade, percée
## de la vitrine et de la porte, garde ses trous).
static func line(parent: Node3D, inner: Vector2, ceiling: float, layout: FacadeLayout, building: BuildingDef) -> void:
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
	# Les cadres des devantures modélisées sont plus profonds que ceux du kit.
	var recess: float = 0.0 if building.front.style.is_empty() else FRAME_RECESS
	front_wall.position = Vector3(0, 0, half.y - recess)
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


## Plinthe et corniche le long des murs du fond et des côtés : sans elles, les
## murs se coupent net au sol et au plafond.
static func trim(parent: Node3D, inner: Vector2, ceiling: float) -> void:
	var half: Vector2 = inner * 0.5
	for band: Array in [[SKIRTING, SKIRTING.y * 0.5, SKIRTING_COLOR], [CORNICE, ceiling - CORNICE.y * 0.5, CORNICE_COLOR]]:
		var size: Vector2 = band[0]
		var inset: float = LINING + size.x * 0.5
		SceneKit.block(parent, Vector3(inner.x, size.y, size.x), Vector3(0, band[1], -half.y + inset), band[2], false)
		for side: float in [-1.0, 1.0]:
			SceneKit.block(parent, Vector3(size.x, size.y, inner.y), Vector3(side * (half.x - inset), band[1], 0), band[2], false)


## Plafond blanc : la dalle de béton, éclairée d'en dessous, restait marron.
static func ceiling_panel(parent: Node3D, inner: Vector2, ceiling: float) -> void:
	SceneKit.block(parent, Vector3(inner.x, 0.02, inner.y), Vector3(0, ceiling - 0.01, 0), CEILING_COLOR, false,
			CEILING_GLOW)


## Mobilier (street.json), posé depuis le mur du fond.
static func furnish(parent: Node3D, placements: Array[Placement], props: PropCatalog, back: float) -> Node3D:
	var furniture: Node3D = Node3D.new()
	furniture.name = "Furniture"
	furniture.position = Vector3(0, 0, back)
	parent.add_child(furniture)
	SceneKit.place_all(furniture, placements, props)
	return furniture


## Personnages du rez-de-chaussée, dans le même repère que le mobilier.
static func populate(parent: Node3D, people: Array[PersonDef], catalog: PeopleCatalog, back: float) -> Node3D:
	var crowd: Node3D = Node3D.new()
	crowd.name = "People"
	crowd.position = Vector3(0, 0, back)
	parent.add_child(crowd)
	PersonBuilder.place_all(crowd, people, catalog)
	return crowd


## Lumière ponctuelle qui s'éteint au loin (l'intérieur ne se voit que de près).
static func light(parent: Node3D, light_name: String, at: Vector3, color: Color, energy: float,
		reach: float) -> OmniLight3D:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.name = light_name
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 35.0
	lamp.distance_fade_length = 10.0
	parent.add_child(lamp)
	return lamp


static func place(parent: Node3D, props: PropCatalog, prop_id: StringName, at: Vector3, yaw: float,
		tint: Color = Color(0, 0, 0, 0)) -> void:
	var prop: PropDef = props.find(prop_id)
	if prop == null:
		return
	var node: Node3D = PropBuilder.build(prop, tint)
	node.position = at
	node.rotation_degrees.y = yaw
	parent.add_child(node, true)


## Limite la distance d'affichage de tout ce qui est dessiné dans `interior`
## (murs, mobilier, gens, étiquettes) : de loin, la rue n'a plus à dessiner
## des centaines d'objets cachés derrière les façades.
static func limit_draw_distance(interior: Node) -> void:
	if interior == null:
		return
	for node: Node in interior.find_children("*", "GeometryInstance3D", true, false):
		var geometry: GeometryInstance3D = node as GeometryInstance3D
		# Dedans, le soleil n'arrive pas : une ombre d'intérieur coûte sans se voir.
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if geometry.visibility_range_end <= 0.0 or geometry.visibility_range_end > DRAW_DISTANCE:
			geometry.visibility_range_end = DRAW_DISTANCE
			geometry.visibility_range_end_margin = DRAW_MARGIN
