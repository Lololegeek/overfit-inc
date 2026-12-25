class_name StreetRobot
extends Node3D
## Un robot de l'atelier du joueur qui se promène dans la rue : les robots à
## roues ou à pattes suivent un couloir de trottoir comme les passants, les
## drones survolent la chaussée. Il s'anime (rotors, pattes, roulis) et dit
## une phrase quand le joueur s'approche. Repère : celui de la rue.

const LOOK_AHEAD: float = 1.2
const LANE_SPEED: float = 1.0
const TURN_SPEED: float = 5.0
const TALK_DISTANCE: float = 2.6
const TALK_TIME: float = 3.5
const TALK_COOLDOWN: float = 12.0
const DRONE_ALTITUDE: float = 3.2
## Vitesse de marche selon l'allure (m/s).
const SPEEDS: Dictionary[StringName, float] = {
	&"wheels": 0.7, &"drone": 2.2, &"legs": 1.3, &"arm": 0.5, &"humanoid": 1.0, &"mecha": 0.8,
}

var look: StringName = &"wheels"
var direction: float = 1.0
var lane: float = 0.0
var robot_name: String = ""

var _lanes: SidewalkLanes
var _lines: PackedStringArray
var _rng: RandomNumberGenerator
var _body: Node3D
## Ce qui répond aux gestes du joueur ; null sans catalogue de réactions.
var reactive: Reactive = null
var _label: SpeechBubble
var _clock: float = 0.0
var _talk_timer: float = 0.0
var _cooldown: float = 0.0
var _speed: float = 1.0


func setup(line_name: String, chassis: RobotChassis, lanes: SidewalkLanes, spot: Vector2, walk_direction: float,
		lines: PackedStringArray, rng: RandomNumberGenerator) -> void:
	name = "Robot"
	robot_name = line_name
	look = chassis.look
	_lanes = lanes
	_lines = lines
	_rng = rng
	direction = walk_direction
	_speed = SPEEDS.get(look, 1.0) * rng.randf_range(0.85, 1.15)
	_clock = rng.randf() * TAU
	if look == &"drone":
		lane = rng.randf_range(-3.0, 3.0)
		position = Vector3(spot.x, DRONE_ALTITUDE, lane)
	else:
		lane = spot.y
		position = Vector3(spot.x, 0.05, spot.y)
	rotation.y = atan2(direction, 0.0)
	_body = RobotModel.build(look, chassis.color, true)
	add_child(_body)
	_label = SpeechLabel.make(RobotModel.height(look))
	add_child(_label)


## Le fait réagir aux gestes du joueur ; à appeler après setup().
func make_reactive(catalog: ReactionCatalog) -> void:
	if catalog == null:
		return
	reactive = Reactive.for_robot(catalog, _label, RobotModel.height(look), RobotModel.radius(look))
	add_child(reactive)


func advance(delta: float, player: Vector3) -> void:
	_clock += delta
	if reactive != null and reactive.is_busy():
		# Il reprendra sa route sans enchaîner sur sa phrase habituelle.
		_talk_timer = 0.0
		_cooldown = TALK_COOLDOWN
		RobotMotion.animate(_body, look, _clock, _speed, true)
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _talk_timer > 0.0:
		_talk_timer -= delta
		if _talk_timer <= 0.0:
			_label.say("")
	elif _cooldown <= 0.0 and not _lines.is_empty() and _near(player):
		_cooldown = TALK_COOLDOWN
		_talk_timer = TALK_TIME
		_label.say("« %s » : %s" % [robot_name, _lines[_rng.randi() % _lines.size()]])
	if _talk_timer > 0.0 and look != &"drone":
		_face(Vector2(player.x - position.x, player.z - position.z), delta)
	elif look == &"drone":
		_fly(delta)
	else:
		_roll(delta)
	_animate()


func _near(player: Vector3) -> bool:
	return Vector2(player.x - position.x, player.z - position.z).length() < TALK_DISTANCE + (2.5 if look == &"drone" else 0.0)


func _roll(delta: float) -> void:
	var target: float = _lanes.steer(position.x, lane, direction, LOOK_AHEAD)
	if is_nan(target) or position.x * direction > (_lanes.x_max if direction > 0.0 else -_lanes.x_min):
		direction = -direction
		target = lane
	lane = target
	position.z = move_toward(position.z, lane, LANE_SPEED * delta)
	if not _lanes.blocked(position.x + direction * 0.5, position.z):
		position.x += direction * _speed * delta
	_face(Vector2(direction * _speed, lane - position.z), delta)


func _fly(delta: float) -> void:
	position.x += direction * _speed * delta
	if position.x * direction > (_lanes.x_max if direction > 0.0 else -_lanes.x_min):
		direction = -direction
		lane = _rng.randf_range(-3.0, 3.0)
	position.z = move_toward(position.z, lane, 0.6 * delta)
	position.y = DRONE_ALTITUDE + sin(_clock * 1.7) * 0.25
	_face(Vector2(direction, 0.0), delta)


func _animate() -> void:
	RobotMotion.animate(_body, look, _clock, _speed, _talk_timer > 0.0)


func _face(motion: Vector2, delta: float) -> void:
	if motion.length_squared() < 0.0001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(motion.x, motion.y), clampf(TURN_SPEED * delta, 0.0, 1.0))
