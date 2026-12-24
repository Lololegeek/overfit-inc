class_name FacadeLayout
extends RefCounted
## Plan d'un bâtiment de la rue : ses quatre murs (avec les trous de la porte
## et des vitrines) et les éléments de façade à poser (fenêtres, vitrines,
## encadrement de porte, store, corniche). Calcul pur, sans nœuds : testable.
## Repère du bâtiment : façade vers +z, sol en y = 0.

const WALL: float = 0.3
const FLOOR_HEIGHT: float = 3.0
const WINDOW_SIZE: Vector2 = Vector2(1.2, 1.5)
const WINDOW_SILL: float = 0.9
const WINDOW_STEP: float = 2.4
## Les fenêtres d'étage sont posées sur le mur (vitre opaque) : décalées vers
## l'extérieur pour que leur vitre affleure devant le mur.
const WINDOW_OUTSET: float = 0.135
const DOOR_SIZE: Vector2 = Vector2(1.6, 2.5)
const STOREFRONT_SIZE: Vector2 = Vector2(1.5, 2.6)
const GARAGE_DOOR_SIZE: Vector2 = Vector2(3.4, 2.7)
const EDGE: float = 0.5


## Un mur : sa largeur, sa hauteur, sa place dans le bâtiment et ses trous.
class Wall:
	var width: float
	var height: float
	var placement: Transform3D
	var openings: Array[Rect2] = []


## Un élément de façade : un décor (data/props.json) et sa pose dans le bâtiment.
class Element:
	var prop: StringName
	var placement: Transform3D

	func _init(prop_id: StringName, at: Transform3D) -> void:
		prop = prop_id
		placement = at


var size: Vector3
var kind: StringName
## Façade en modules du kit (FacadeKitPlan) : les murs ne servent plus qu'aux
## collisions.
var kit: bool = false
var walls: Array[Wall] = []
var elements: Array[Element] = []
## Baie de la porte dans le repère du bâtiment (vide : pas de porte).
var door: Rect2 = Rect2()
## Trou de la porte de garage, fermé par un rideau métallique.
var garage_door: Rect2 = Rect2()
## Pilier de chaque côté d'une travée vitrée (avant étirement).
var shopfront_inset: float = FacadeKitPlan.SHOPFRONT_INSET
## Vitrines du rez-de-chaussée, à boucher par la boutique.
var storefronts: Array[Rect2] = []


static func plan(building: BuildingDef) -> FacadeLayout:
	var layout: FacadeLayout = FacadeLayout.new()
	layout.size = building.size
	layout.kind = building.kind
	layout.kit = building.kit
	if not building.front.style.is_empty():
		layout.shopfront_inset = building.front.pillar_width()
	layout._plan_walls()
	if layout.kit:
		FacadeKitPlan.fill(layout)
	else:
		layout._plan_ground_floor()
		layout._plan_upper_windows()
		layout._plan_cornice()
	return layout


func floors() -> int:
	return maxi(1, floori(size.y / FLOOR_HEIGHT))


## Haut des murs : un nombre entier d'étages pour une façade en kit.
func top() -> float:
	return floors() * FLOOR_HEIGHT if kit else size.y


## Trous du mur de façade vus de l'intérieur : passages et vitrines.
func see_through() -> Array[Rect2]:
	var result: Array[Rect2] = front().openings.duplicate()
	for bay: Rect2 in storefronts:
		if not result.has(bay):
			result.append(bay)
	return result


## Hauteur sous plafond du rez-de-chaussée.
func ground_ceiling() -> float:
	return FLOOR_HEIGHT if floors() > 1 else top() - 0.3


## La porte est une vraie baie ouverte (on entre à pied) : boutiques, squat,
## et hall d'entrée des locaux.
func has_open_door() -> bool:
	return kind == &"shop" or kind == &"squat" or kind == &"site"


## Fenêtres vitrées, ou condamnées par des planches dans un squat.
func window_prop() -> StringName:
	return &"boarded_window" if kind == &"squat" else &"window"


## Les boutiques ont une enseigne au-dessus de la vitrine ; les autres
## bâtiments au-dessus de la marquise de la porte.
func sign_height() -> float:
	if kit and kind == &"shop":
		return FacadeKitPlan.SHOPFRONT_HEIGHT + 0.18
	return DOOR_SIZE.y + 0.85


func front() -> Wall:
	return walls[0]


func _plan_walls() -> void:
	var half: Vector3 = size * 0.5
	# Façade et arrière sur toute la largeur, côtés entre les deux.
	walls.append(_wall(size.x, Transform3D(Basis.IDENTITY, Vector3(0, 0, half.z))))
	walls.append(_wall(size.z - WALL * 2.0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(half.x, 0, 0))))
	walls.append(_wall(size.x, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -half.z))))
	walls.append(_wall(size.z - WALL * 2.0, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-half.x, 0, 0))))


func _wall(width: float, placement: Transform3D) -> Wall:
	var wall: Wall = Wall.new()
	wall.width = width
	wall.height = top()
	wall.placement = placement
	return wall


func _plan_ground_floor() -> void:
	var half_width: float = size.x * 0.5
	match kind:
		&"shop":
			var door_x: float = half_width - EDGE - DOOR_SIZE.x * 0.5
			door = Rect2(door_x - DOOR_SIZE.x * 0.5, 0.0, DOOR_SIZE.x, DOOR_SIZE.y)
			var start: float = -half_width + EDGE
			var room: float = door.position.x - 0.3 - start
			var count: int = maxi(1, floori(room / STOREFRONT_SIZE.x))
			var left: float = start + (room - count * STOREFRONT_SIZE.x) * 0.5
			for index: int in count:
				var bay: Rect2 = Rect2(left + index * STOREFRONT_SIZE.x, 0.0, STOREFRONT_SIZE.x, STOREFRONT_SIZE.y)
				storefronts.append(bay)
				front().openings.append(bay)
				_add(&"storefront", front(), bay.get_center().x, 0.0, 0.0)
			front().openings.append(door)
			_add(&"door_frame", front(), door.get_center().x, 0.0, 0.0)
			for index: int in ceili(door.position.x - 0.3 - start):
				_add(&"awning", front(), start + 0.5 + index, STOREFRONT_SIZE.y + 0.35, 0.0)
		&"garage":
			garage_door = Rect2(-GARAGE_DOOR_SIZE.x * 0.5, 0.0, GARAGE_DOOR_SIZE.x, GARAGE_DOOR_SIZE.y)
		_:
			door = Rect2(-DOOR_SIZE.x * 0.5, 0.0, DOOR_SIZE.x, DOOR_SIZE.y)
			front().openings.append(door)
			_add(&"door_frame", front(), 0.0, 0.0, 0.0)
			for x: float in _columns(size.x):
				if absf(x) > DOOR_SIZE.x * 0.5 + WINDOW_SIZE.x * 0.5 + 0.4:
					_add(window_prop(), front(), x, WINDOW_SILL, WINDOW_OUTSET)


func _plan_upper_windows() -> void:
	for level: int in range(1, floors()):
		var sill: float = level * FLOOR_HEIGHT + WINDOW_SILL
		if sill + WINDOW_SIZE.y > size.y - 0.4:
			break
		for side: int in 4:
			var wall: Wall = walls[side]
			# L'arrière ne se voit pas depuis la rue.
			if side == 2:
				continue
			for x: float in _columns(wall.width):
				_add(window_prop(), wall, x, sill, WINDOW_OUTSET)
	# Rez-de-chaussée des côtés pour les lieux et les immeubles (pas les
	# boutiques collées les unes aux autres).
	if kind == &"site" or kind == &"decor" or kind == &"squat":
		for side: int in [1, 3]:
			for x: float in _columns(walls[side].width):
				_add(window_prop(), walls[side], x, WINDOW_SILL, WINDOW_OUTSET)


func _plan_cornice() -> void:
	for index: int in ceili(size.x):
		_add(&"cornice", front(), -size.x * 0.5 + 0.5 + index, size.y - 0.24, 0.0)


## Abscisses des colonnes de fenêtres d'un mur, centrées.
static func _columns(width: float) -> Array[float]:
	var count: int = floori((width - 1.0) / WINDOW_STEP)
	var result: Array[float] = []
	for index: int in count:
		result.append((float(index) - float(count - 1) * 0.5) * WINDOW_STEP)
	return result


func _add(prop: StringName, wall: Wall, x: float, y: float, outset: float) -> void:
	var local: Transform3D = Transform3D(Basis.IDENTITY, Vector3(x, y, outset))
	elements.append(Element.new(prop, wall.placement * local))
