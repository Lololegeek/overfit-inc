class_name StreetRobots
extends Node3D
## Les robots du joueur dans la rue : un échantillon de chaque gamme au travail
## (au plus MAX_VISIBLE en tout, pour le téléphone), recréé quand l'atelier
## change. Enfant de la rue : tout est dans son repère.

const MAX_VISIBLE: int = 10
## Robots montrés par gamme : un pour 1, puis un de plus tous les 4 robots.
const UNITS_PER_EXTRA: int = 4

var _lanes: SidewalkLanes
var _robots: Array[StreetRobot] = []
var _signature: String = ""
var _reactions: ReactionCatalog = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(lanes: SidewalkLanes, reactions: ReactionCatalog = null) -> void:
	_reactions = reactions
	name = "Robots"
	_lanes = lanes
	_rng.seed = 0xB07


## Fait correspondre les robots visibles aux gammes au travail.
func sync(company: Company) -> void:
	var settings: RobotSettings = company.data.robots
	var plan: Array[Array] = shown(company.robots, settings)
	var signature: String = str(plan.map(func(entry: Array) -> String: return "%s:%d" % [entry[0].id, entry[1]]))
	if signature == _signature:
		return
	_signature = signature
	for robot: StreetRobot in _robots:
		robot.queue_free()
	_robots.clear()
	for entry: Array in plan:
		var line: RobotLine = entry[0]
		var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
		for index: int in int(entry[1]):
			var spot: Vector2 = _lanes.random_spot(_rng)
			if is_nan(spot.x):
				continue
			var robot: StreetRobot = StreetRobot.new()
			robot.setup(line.name, chassis, _lanes, spot, 1.0 if _rng.randf() < 0.5 else -1.0, settings.chatter, _rng)
			robot.make_reactive(_reactions)
			add_child(robot, true)
			_robots.append(robot)


## [gamme, nombre montré] pour chaque gamme au travail, dans la limite de MAX_VISIBLE.
static func shown(robots: Robots, settings: RobotSettings) -> Array[Array]:
	var plan: Array[Array] = []
	var left: int = MAX_VISIBLE
	for line: RobotLine in robots.lines:
		if line.units <= 0 or left <= 0 or settings.find_chassis(line.chassis_id) == null:
			continue
		var count: int = mini(left, 1 + (line.units - 1) / UNITS_PER_EXTRA)
		plan.append([line, count])
		left -= count
	return plan


func robots() -> Array[StreetRobot]:
	return _robots


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var player: Vector3 = to_local(camera.global_position) if camera != null else Vector3(INF, 0, INF)
	for robot: StreetRobot in _robots:
		robot.advance(delta, player)
