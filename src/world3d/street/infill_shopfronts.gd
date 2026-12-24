class_name InfillShopfronts
extends RefCounted
## Devantures modélisées des immeubles mitoyens de la rue : travées vitrées,
## porte fermée, étalage peu profond derrière la vitre et nom peint sur le
## bandeau. On n'y entre pas. Les immeubles du fond gardent ShopfrontKit.

const BAY: float = 3.0
## Avancée de la devanture devant l'immeuble : la profondeur de l'étalage.
const OUTSET: float = 0.42
const HEAD: float = 3.06
const LETTERING_Y: float = 2.82
## Devant les consoles moulurées des devantures en bois.
const LETTERING_Z: float = 0.3
const LETTERING_SIZE: int = 60
const AWNING_AT: Vector3 = Vector3(0, 2.56, 0.16)
const DISPLAY_RANGE: float = 45.0


## Une travée : son centre, son étirement, et si c'est la porte.
class Bay:
	var x: float
	var stretch: float
	var is_door: bool


## Découpe une façade de `width` mètres : la porte est au bout, à droite ou à
## gauche ; un commerce étroit n'a que sa porte entre deux petites vitres.
static func bays(width: float, door_on_left: bool) -> Array[Bay]:
	var result: Array[Bay] = []
	var count: int = maxi(1, roundi(width / BAY))
	var step: float = width / float(count)
	for index: int in count:
		var bay: Bay = Bay.new()
		bay.x = -width * 0.5 + step * (float(index) + 0.5)
		bay.stretch = step / BAY
		bay.is_door = index == (0 if door_on_left else count - 1)
		result.append(bay)
	return result


static func build(parent: Node3D, placement: Transform3D, building: SkylinePlan.Building, shop: InfillShopDef,
		props: PropCatalog, door_on_left: bool) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Shopfront"
	root.transform = placement * Transform3D(Basis.IDENTITY, Vector3(building.x, 0, OUTSET))
	parent.add_child(root, true)
	var fronts: Array[Transform3D] = []
	var doors: Array[Transform3D] = []
	for bay: Bay in bays(building.width, door_on_left):
		var at: Transform3D = Transform3D(Basis.from_scale(Vector3(bay.stretch, 1, 1)), Vector3(bay.x, 0, 0))
		(doors if bay.is_door else fronts).append(at)
	_row(root, props, StringName("front_%s" % shop.style), shop.paint, fronts)
	_row(root, props, StringName("front_%s_closed" % shop.style), shop.paint, doors)
	# Sans grande vitrine, l'étalage se devine derrière les vitres de la porte.
	_row(root, props, shop.display, Color(0, 0, 0, 0), fronts if not fronts.is_empty() else doors)
	if shop.has_awning:
		var awnings: Array[Transform3D] = []
		for at: Transform3D in fronts:
			awnings.append(at.translated(AWNING_AT))
		_row(root, props, &"shop_awning", shop.paint, awnings)
	_lettering(root, building.width, shop)
	return root


static func _row(root: Node3D, props: PropCatalog, prop_id: StringName, tint: Color, at: Array[Transform3D]) -> void:
	var prop: PropDef = props.find(prop_id)
	if prop == null or at.is_empty():
		return
	root.add_child(PropBuilder.build_row(prop, tint, at, false), true)


static func _lettering(root: Node3D, width: float, shop: InfillShopDef) -> void:
	var sign_def: SignDef = SignDef.new()
	sign_def.text = shop.title
	sign_def.position = Vector3(0, LETTERING_Y, LETTERING_Z)
	sign_def.color = Color(0.97, 0.88, 0.66)
	# Le nom tient sur une ligne, même sur une façade étroite.
	var fits: float = (width - 0.6) / (float(shop.title.length()) * 0.62 * SceneKit.SIGN_PIXEL_SIZE)
	sign_def.font_size = mini(LETTERING_SIZE, floori(fits))
	var label: Label3D = SceneKit.sign_label(sign_def)
	label.name = "Lettering"
	label.outline_size = 0
	label.shaded = true
	label.visibility_range_end = DISPLAY_RANGE
	root.add_child(label)


## Bandeau de pierre au-dessus de la devanture et joues de part et d'autre :
## elles raccordent l'avancée à l'immeuble. Rend
## [centre, taille, assombrissement de la pierre] de chaque boîte.
static func surround(building: SkylinePlan.Building) -> Array[Array]:
	var result: Array[Array] = []
	var head: float = SkylinePlan.GROUND_FLOOR - HEAD
	result.append([Vector3(building.x, HEAD + head * 0.5, OUTSET * 0.5), Vector3(building.width, head, OUTSET), 0.22])
	# Larmiers en haut et en bas du bandeau, sinon un grand aplat clair.
	for ledge: Vector2 in [Vector2(HEAD + 0.1, 0.1), Vector2(SkylinePlan.GROUND_FLOOR - 0.06, 0.18)]:
		result.append([Vector3(building.x, ledge.x, OUTSET * 0.5 + ledge.y * 0.5),
				Vector3(building.width, 0.12, OUTSET + ledge.y), 0.32])
	for side: float in [-1.0, 1.0]:
		result.append([Vector3(building.x + side * (building.width * 0.5 - 0.04), HEAD * 0.5, OUTSET * 0.5 - 0.04),
				Vector3(0.08, HEAD, OUTSET - 0.08), 0.3])
	return result
