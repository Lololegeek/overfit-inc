class_name SkylinePlan
extends RefCounted
## Plan des immeubles du fond de la rue : des rangées continues d'immeubles de
## ville à la française (3 à 6 étages, enduits clairs, briques, volets, balcons,
## toits en zinc), plus quelques tours. Calcul pur, sans nœuds : testable.

const FLOOR: float = 3.1
const GROUND_FLOOR: float = 3.8
const DEPTH: float = 14.0
const WINDOW: Vector2 = Vector2(1.15, 1.6)
const WINDOW_STEP: float = 2.5
const WINDOW_SILL: float = 0.85

## Revêtements et teintes des façades (enduits pâles, briques, crépi jaune).
const FACADES: Array[Array] = [
	[&"plaster", Color(0.96, 0.9, 0.8)], [&"plaster", Color(0.93, 0.83, 0.68)],
	[&"plaster", Color(0.95, 0.8, 0.72)], [&"plaster", Color(0.86, 0.86, 0.84)],
	[&"plaster", Color(0.82, 0.87, 0.9)], [&"yellow_plaster", Color(1.0, 0.95, 0.88)],
	[&"red_brick", Color(1.0, 1.0, 1.0)], [&"white_brick", Color(0.95, 0.93, 0.9)],
	[&"painted_plaster", Color(0.97, 0.93, 0.86)],
]
const SHUTTERS: Array[Color] = [
	Color(0.27, 0.42, 0.33), Color(0.3, 0.42, 0.55), Color(0.55, 0.55, 0.52),
	Color(0.62, 0.3, 0.24), Color(0.9, 0.88, 0.82),
]
const SHOPS: Array[Color] = [
	Color(0.13, 0.16, 0.2), Color(0.35, 0.12, 0.12), Color(0.12, 0.25, 0.2),
	Color(0.42, 0.33, 0.2), Color(0.2, 0.2, 0.24),
]
const STONE: Color = Color(0.86, 0.83, 0.77)
const ZINC: Color = Color(0.4, 0.45, 0.5)
const IRON: Color = Color(0.12, 0.12, 0.13)


## Un immeuble du fond, dans le repère de sa rangée (façade vers +z, sol en y = 0).
class Building:
	var x: float
	var width: float
	var floors: int
	var surface: StringName
	var tint: Color
	var shutters: Color
	var shop: Color
	var has_shutters: bool
	var has_balconies: bool
	var has_mansard: bool
	var is_tower: bool

	func height() -> float:
		return GROUND_FLOOR + floors * FLOOR

	func window_columns() -> int:
		return maxi(1, floori((width - 1.2) / WINDOW_STEP))


## Rangée continue d'immeubles entre `from_x` et `to_x`.
static func row(from_x: float, to_x: float, seed_value: int) -> Array[Building]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var buildings: Array[Building] = []
	var x: float = from_x
	while x < to_x:
		var building: Building = Building.new()
		building.is_tower = rng.randf() < 0.05
		building.width = rng.randf_range(16.0, 24.0) if building.is_tower else rng.randf_range(8.5, 16.0)
		building.x = x + building.width * 0.5
		building.floors = rng.randi_range(9, 13) if building.is_tower else rng.randi_range(3, 6)
		var facade: Array = FACADES[rng.randi() % FACADES.size()]
		building.surface = &"facade_tiles" if building.is_tower else facade[0]
		building.tint = Color(0.92, 0.93, 0.95) if building.is_tower else (facade[1] as Color)
		building.shutters = SHUTTERS[rng.randi() % SHUTTERS.size()]
		building.shop = SHOPS[rng.randi() % SHOPS.size()]
		building.has_shutters = not building.is_tower and rng.randf() < 0.55
		building.has_balconies = not building.is_tower and rng.randf() < 0.5
		building.has_mansard = not building.is_tower and rng.randf() < 0.45
		buildings.append(building)
		# Rangées mitoyennes, avec de temps en temps une petite cour.
		x += building.width + (rng.randf_range(2.0, 5.0) if rng.randf() < 0.12 else 0.0)
	return buildings


## Fenêtres d'étage d'un immeuble : centre bas de chaque baie, façade en z = 0.
static func windows(building: Building) -> Array[Vector3]:
	var result: Array[Vector3] = []
	var columns: int = building.window_columns()
	for level: int in building.floors:
		var y: float = GROUND_FLOOR + level * FLOOR + WINDOW_SILL
		for column: int in columns:
			var offset: float = (float(column) - float(columns - 1) * 0.5) * WINDOW_STEP
			result.append(Vector3(building.x + offset, y, 0.0))
	return result


## Trous entre les bâtiments d'un côté de la rue (x de début et de fin), à
## combler pour que la rue soit bordée d'immeubles mitoyens. Les trous trop
## étroits ou trop larges (le square) restent ouverts.
static func gaps(spans: Array[Vector2], min_gap: float = 2.5, max_gap: float = 12.0) -> Array[Vector2]:
	var sorted: Array[Vector2] = spans.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var result: Array[Vector2] = []
	for index: int in range(1, sorted.size()):
		var from: float = sorted[index - 1].y
		var to: float = sorted[index].x
		if to - from >= min_gap and to - from <= max_gap:
			result.append(Vector2(from + 0.1, to - 0.1))
	return result


## Immeubles bas qui remplissent exactement des trous de la rue.
static func infill(holes: Array[Vector2], seed_value: int) -> Array[Building]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var buildings: Array[Building] = []
	for hole: Vector2 in holes:
		var building: Building = Building.new()
		building.width = hole.y - hole.x
		building.x = (hole.x + hole.y) * 0.5
		building.floors = rng.randi_range(1, 3)
		var facade: Array = FACADES[rng.randi() % FACADES.size()]
		building.surface = facade[0]
		building.tint = facade[1]
		building.shutters = SHUTTERS[rng.randi() % SHUTTERS.size()]
		building.shop = SHOPS[rng.randi() % SHOPS.size()]
		building.has_shutters = rng.randf() < 0.6
		building.has_balconies = false
		building.has_mansard = rng.randf() < 0.4
		buildings.append(building)
	return buildings
