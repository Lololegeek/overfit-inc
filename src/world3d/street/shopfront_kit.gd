class_name ShopfrontKit
extends RefCounted
## Devanture de rez-de-chaussée d'un immeuble de la rue : piliers, enseigne avec
## son lettrage, vitrine encadrée (vitres qui s'allument la nuit), porte vitrée,
## soubassement, et selon l'immeuble un store rayé ou un rideau métallique à
## moitié baissé. Remplace l'aplat de couleur qui servait de boutique.
## Calcul pur : ajoute des boîtes colorées et des vitres aux listes reçues.

const BASE: float = 0.3
const SIGN_Y: float = 3.2
const KICK: float = 0.55
const TOP: float = 2.75
const DOOR_WIDTH: float = 1.0
const LETTERING: Color = Color(0.95, 0.9, 0.76)
const METAL: Color = Color(0.56, 0.58, 0.6)
const AWNINGS: Array[Array] = [
	[Color(0.72, 0.16, 0.14), Color(0.95, 0.93, 0.88)],
	[Color(0.16, 0.38, 0.27), Color(0.93, 0.9, 0.8)],
	[Color(0.15, 0.2, 0.38), Color(0.94, 0.94, 0.92)],
	[Color(0.85, 0.55, 0.15), Color(0.96, 0.93, 0.85)],
]


## Ajoute la devanture de `building` (repère de rangée, façade vers +z).
static func add(details: Array[Array], panes: Array[Array], placement: Transform3D,
		building: SkylinePlan.Building, rng: RandomNumberGenerator) -> void:
	var x: float = building.x
	var width: float = building.width
	var paint: Color = building.shop
	var inner: float = width - 1.2
	# Piliers de part et d'autre et bandeau d'enseigne avec sa corniche.
	for side: float in [-1.0, 1.0]:
		_box(details, placement, Vector3(x + side * (width * 0.5 - 0.3), 1.75, BASE + 0.1), Vector3(0.6, 3.5, 0.2), paint.darkened(0.25))
	_box(details, placement, Vector3(x, SIGN_Y, BASE + 0.14), Vector3(width - 0.2, 0.62, 0.22), paint)
	_box(details, placement, Vector3(x, SIGN_Y + 0.38, BASE + 0.2), Vector3(width, 0.12, 0.32), paint.darkened(0.35))
	_box(details, placement, Vector3(x, SIGN_Y, BASE + 0.26), Vector3(minf(inner * 0.62, 4.5), 0.24, 0.02), LETTERING)
	# Soubassement sous la vitrine.
	_box(details, placement, Vector3(x, KICK * 0.5, BASE + 0.05), Vector3(inner, KICK, 0.1), paint.darkened(0.15))
	# Porte vitrée d'un côté, vitrine sur le reste.
	var door_side: float = -1.0 if rng.randf() < 0.5 else 1.0
	var door_x: float = x + door_side * (inner * 0.5 - DOOR_WIDTH * 0.5)
	var glass_width: float = inner - DOOR_WIDTH - 0.12
	var glass_x: float = x - door_side * (DOOR_WIDTH + 0.12) * 0.5
	_box(details, placement, Vector3(door_x, 1.2, BASE + 0.02), Vector3(DOOR_WIDTH, 2.4, 0.06), paint.darkened(0.3))
	_pane(panes, placement, Vector3(door_x, 1.35, BASE + 0.06), Vector2(DOOR_WIDTH - 0.24, 1.8), rng)
	_box(details, placement, Vector3(door_x, 2.55, BASE + 0.04), Vector3(DOOR_WIDTH, 0.3, 0.08), paint.darkened(0.3))
	var glass_height: float = TOP - KICK
	var glass_center: Vector3 = Vector3(glass_x, KICK + glass_height * 0.5, BASE)
	_pane(panes, placement, glass_center + Vector3(0, 0, 0.02), Vector2(glass_width, glass_height), rng)
	# Cadre de la vitrine et meneaux.
	_box(details, placement, Vector3(glass_x, TOP + 0.04, BASE + 0.06), Vector3(glass_width + 0.1, 0.1, 0.1), paint)
	_box(details, placement, Vector3(glass_x, KICK + 0.03, BASE + 0.12), Vector3(glass_width + 0.1, 0.06, 0.2), SkylinePlan.STONE)
	var mullions: int = maxi(1, floori(glass_width / 1.5))
	for index: int in mullions + 1:
		var mx: float = glass_x - glass_width * 0.5 + glass_width * float(index) / float(mullions)
		_box(details, placement, Vector3(mx, KICK + glass_height * 0.5, BASE + 0.06), Vector3(0.07, glass_height, 0.08), paint)
	var style: float = rng.randf()
	if style < 0.4:
		_awning(details, placement, x, inner, rng)
	elif style < 0.65:
		_shutter(details, placement, glass_x, glass_width, rng.randf_range(0.35, 0.8))


## Store en toile rayée, incliné au-dessus de la vitrine.
static func _awning(details: Array[Array], placement: Transform3D, x: float, width: float,
		rng: RandomNumberGenerator) -> void:
	var colors: Array = AWNINGS[rng.randi() % AWNINGS.size()]
	var depth: float = 1.3
	var tilt: Basis = Basis(Vector3.RIGHT, deg_to_rad(24.0))
	var origin: Vector3 = Vector3(x, TOP + 0.2, BASE + 0.1)
	var stripes: int = maxi(2, roundi(width / 0.45))
	var stripe: float = width / float(stripes)
	for index: int in stripes:
		var sx: float = -width * 0.5 + stripe * (float(index) + 0.5)
		var center: Vector3 = origin + tilt * Vector3(sx, 0.0, depth * 0.5)
		details.append([placement * Transform3D(tilt.scaled_local(Vector3(stripe, 0.04, depth)), center), colors[index % 2]])
	# Lambrequin (le rabat droit au bout du store).
	var edge: Vector3 = origin + tilt * Vector3(0.0, 0.0, depth)
	for index: int in stripes:
		var sx2: float = -width * 0.5 + stripe * (float(index) + 0.5)
		_box(details, placement, edge + Vector3(sx2, -0.12, 0.0), Vector3(stripe, 0.24, 0.03), colors[index % 2])


## Rideau métallique ondulé, baissé jusqu'à `share` de la vitrine.
static func _shutter(details: Array[Array], placement: Transform3D, x: float, width: float, share: float) -> void:
	var drop: float = (TOP - KICK) * share
	_box(details, placement, Vector3(x, TOP + 0.14, BASE + 0.16), Vector3(width + 0.16, 0.28, 0.3), METAL.darkened(0.2))
	_box(details, placement, Vector3(x, TOP - drop * 0.5, BASE + 0.1), Vector3(width, drop, 0.03), METAL)
	var ribs: int = floori(drop / 0.16)
	for index: int in ribs:
		_box(details, placement, Vector3(x, TOP - 0.08 - index * 0.16, BASE + 0.12), Vector3(width, 0.035, 0.02), METAL.darkened(0.12))
	_box(details, placement, Vector3(x, TOP - drop, BASE + 0.13), Vector3(width, 0.06, 0.05), METAL.darkened(0.3))


static func _pane(panes: Array[Array], placement: Transform3D, center: Vector3, size: Vector2,
		rng: RandomNumberGenerator) -> void:
	panes.append([placement * Transform3D(Basis.IDENTITY.scaled(Vector3(size.x, size.y, 0.03)), center),
			NightGlass.pane_color(rng)])


static func _box(details: Array[Array], placement: Transform3D, center: Vector3, size: Vector3, color: Color) -> void:
	details.append([placement * Transform3D(Basis.IDENTITY.scaled(size), center), color])
