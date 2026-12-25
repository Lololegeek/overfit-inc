class_name GarageRobots
extends Node3D
## Les robots de l'atelier font leur ronde dans le garage : un robot par gamme
## qui sait se déplacer dans une pièce (aspirateur, chien, humanoïde, drone),
## deux au plus. Recréés quand l'atelier change. Enfant du garage.

const MAX_VISIBLE: int = 2
## Allures qui tiennent dans le garage (le bras est fixe, le mécha trop grand).
const ROAMING: Array[StringName] = [&"wheels", &"legs", &"humanoid", &"drone"]
## Boucle dans la partie libre du sol (entre le lit, le bureau, l'étagère et l'établi).
const LOOP: PackedVector3Array = [
	Vector3(-1.8, 0.02, -1.8), Vector3(1.5, 0.02, -1.8), Vector3(1.5, 0.02, 0.35), Vector3(-1.8, 0.02, 0.35),
]
const SPEEDS: Dictionary[StringName, float] = {&"wheels": 0.35, &"legs": 0.5, &"humanoid": 0.45, &"drone": 0.9}

var _robots: Array[GarageRobot] = []
var _signature: String = ""
## Réponses aux gestes du joueur ; à donner avant le premier sync().
var reactions: ReactionCatalog = null


func _init() -> void:
	name = "GarageRobots"


func sync(company: Company) -> void:
	var settings: RobotSettings = company.data.robots
	var picked: Array[RobotChassis] = []
	var names: PackedStringArray = []
	var parts: PackedStringArray = []
	for line: RobotLine in company.robots.lines:
		var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
		if chassis == null or line.units <= 0 or not ROAMING.has(chassis.look) or picked.size() >= MAX_VISIBLE:
			continue
		picked.append(chassis)
		names.append(line.name)
		parts.append("%d:%s" % [line.id, chassis.id])
	var signature: String = "|".join(parts)
	if signature == _signature:
		return
	_signature = signature
	for robot: GarageRobot in _robots:
		remove_child(robot)
		robot.queue_free()
	_robots.clear()
	for i: int in picked.size():
		var robot: GarageRobot = GarageRobot.new()
		# Le deuxième robot part du coin opposé de la boucle.
		robot.setup(picked[i], LOOP, i * 2, SPEEDS.get(picked[i].look, 0.4), names[i], settings.chatter)
		robot.make_reactive(reactions)
		add_child(robot, true)
		_robots.append(robot)


func robots() -> Array[GarageRobot]:
	return _robots


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var viewer: Vector3 = to_local(camera.global_position) if camera != null else Vector3(INF, 0, INF)
	for robot: GarageRobot in _robots:
		robot.advance(delta, viewer)
