class_name SidewalkLanes
extends RefCounted
## Où marchent les passants (calcul pur, repère de la rue) : deux couloirs
## par trottoir, le long de la route, et les décors du trottoir à contourner
## (lampadaires, bancs, abribus...). Un passant change de couloir devant un
## obstacle, ou fait demi-tour si les deux sont pris.

## Distance au bord de la route des deux couloirs, en part de la largeur du
## trottoir.
const LANE_SHARES: Array[float] = [0.38, 0.72]
## Marge autour d'un obstacle (moitié de la largeur d'un passant et un peu d'air).
const CLEARANCE: float = 0.35
## Profondeur maximale d'un obstacle en travers du trottoir.
const MAX_DEPTH: float = 0.6
## Les passants font demi-tour avant le bout de la route.
const END_MARGIN: float = 6.0

## Couloirs : z, deux par côté ([nord intérieur, nord extérieur, sud intérieur, sud extérieur]).
var lanes: Array[float] = []
var x_min: float = 0.0
var x_max: float = 0.0
## Obstacles : x, z et demi-longueur le long de la route.
var _obstacles: Array[Vector3] = []


static func plan(street: StreetDef, walkers: WalkerDef) -> SidewalkLanes:
	var plan_: SidewalkLanes = SidewalkLanes.new()
	var curb: float = street.road_width * 0.5
	for side: float in [-1.0, 1.0]:
		for share: float in LANE_SHARES:
			plan_.lanes.append(side * (curb + street.sidewalk_width * share))
	var half_length: float = minf(street.road_length * 0.5, street.bounds.size.x * 0.5)
	plan_.x_min = -half_length + END_MARGIN
	plan_.x_max = half_length - END_MARGIN
	for placement: Placement in street.placements:
		for at: Vector3 in placement.positions():
			if absf(at.z) >= curb - 0.2 and absf(at.z) <= curb + street.sidewalk_width + 0.2:
				plan_._obstacles.append(Vector3(at.x, at.z, walkers.obstacle_size(placement.prop_id)))
	for person: PersonDef in street.people:
		plan_._obstacles.append(Vector3(person.position.x, person.position.z, 0.3))
	return plan_


## Côté du trottoir (-1 nord, 1 sud) d'un couloir.
static func side_of(z: float) -> float:
	return signf(z)


func blocked(x: float, z: float) -> bool:
	for obstacle: Vector3 in _obstacles:
		var depth: float = minf(obstacle.z, MAX_DEPTH)
		if absf(x - obstacle.x) < obstacle.z + CLEARANCE and absf(z - obstacle.y) < depth + CLEARANCE:
			return true
	return false


## Couloir à suivre pour avancer de `look` mètres dans le sens `direction` :
## le couloir actuel s'il est libre, sinon l'autre couloir du même trottoir,
## sinon NAN (demi-tour).
func steer(x: float, lane: float, direction: float, look: float) -> float:
	var ahead: float = x + direction * look
	if not blocked(ahead, lane):
		return lane
	for other: float in lanes:
		if other != lane and side_of(other) == side_of(lane) and not blocked(ahead, other) \
				and not blocked(x, other):
			return other
	return NAN


## Point de départ libre, au hasard, ou Vector2(NAN, NAN) après trop d'essais.
func random_spot(rng: RandomNumberGenerator) -> Vector2:
	for attempt: int in 40:
		var lane: float = lanes[rng.randi() % lanes.size()]
		var x: float = rng.randf_range(x_min, x_max)
		if not blocked(x, lane):
			return Vector2(x, lane)
	return Vector2(NAN, NAN)
