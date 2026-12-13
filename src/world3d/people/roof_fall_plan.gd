class_name RoofFallPlan
extends RefCounted
## Où et quand quelqu'un tombe d'un toit : un bord de toit devant le joueur,
## ni trop près ni trop loin, et le délai avant la prochaine chute. Calcul pur
## (repère de la rue), testable sans scène.

## Cosinus minimal entre le regard du joueur et la direction du toit.
const MIN_FACING: float = 0.55
## Distance du point de chute devant la façade.
const LANDING_OUTSET: float = 1.6


## Un bord de toit : le point de départ (sur l'acrotère) et le point d'arrivée
## sur le trottoir, devant la façade.
class Spot:
	var top: Vector3
	var ground: Vector3

	func _init(from: Vector3, to: Vector3) -> void:
		top = from
		ground = to


## Bords de toit de chaque bâtiment (sauf le garage), au milieu de la façade.
static func spots(buildings: Array[BuildingDef]) -> Array[Spot]:
	var result: Array[Spot] = []
	for building: BuildingDef in buildings:
		if building.kind == &"garage":
			continue
		var top: float = FacadeLayout.plan(building).top()
		var basis: Basis = Basis(Vector3.UP, deg_to_rad(building.rotation_y))
		var front: float = building.size.z * 0.5
		for x: float in [-building.size.x * 0.25, building.size.x * 0.25]:
			var edge: Vector3 = building.position + basis * Vector3(x, top, front - 0.25)
			var landing: Vector3 = building.position + basis * Vector3(x, 0.05, front + LANDING_OUTSET)
			result.append(Spot.new(edge, landing))
	return result


## Le bord de toit le plus proche de `target` (à moins de `reach` à plat),
## avec `target` pour point d'arrivée : la voiture garée, par exemple. Null
## si aucun toit n'est assez près.
static func onto(candidates: Array[Spot], target: Vector3, reach: float) -> Spot:
	var best: Spot = null
	var best_distance: float = reach
	for spot: Spot in candidates:
		var distance: float = Vector2(spot.top.x - target.x, spot.top.z - target.z).length()
		if distance <= best_distance:
			best_distance = distance
			best = spot
	return Spot.new(best.top, target) if best != null else null


## Le bord de toit le mieux placé pour être vu, ou null.
static func choose(candidates: Array[Spot], eye: Vector3, forward: Vector3, falls: RoofFallDef,
		rng: RandomNumberGenerator) -> Spot:
	var look: Vector3 = Vector3(forward.x, 0.0, forward.z).normalized()
	var visible: Array[Spot] = []
	for spot: Spot in candidates:
		var to_spot: Vector3 = Vector3(spot.ground.x - eye.x, 0.0, spot.ground.z - eye.z)
		var distance: float = to_spot.length()
		if distance < falls.min_distance or distance > falls.max_distance:
			continue
		if look.dot(to_spot / distance) < MIN_FACING:
			continue
		visible.append(spot)
	if visible.is_empty():
		return null
	return visible[rng.randi() % visible.size()]


static func next_delay(falls: RoofFallDef, rng: RandomNumberGenerator) -> float:
	return rng.randf_range(falls.min_delay, falls.max_delay)
