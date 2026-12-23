class_name GarageRobot
extends Node3D
## Un robot de l'atelier qui fait sa ronde dans le garage : les robots au sol
## suivent une boucle dans la partie libre de la pièce, le drone tourne en
## rond sous le plafond. Décor seulement (pas de collision). Repère : le garage.

const TURN_SPEED: float = 4.0
const DRONE_ALTITUDE: float = 1.85
const DRONE_CENTER: Vector3 = Vector3(0.0, DRONE_ALTITUDE, -0.7)
const DRONE_RADIUS: float = 1.2

var look: StringName = &"wheels"
var _loop: PackedVector3Array
var _target: int = 1
var _speed: float = 0.5
var _clock: float = 0.0
var _body: Node3D


func setup(chassis: RobotChassis, loop: PackedVector3Array, start: int, speed: float) -> void:
	name = "GarageRobot"
	look = chassis.look
	_loop = loop
	_speed = speed
	_body = RobotModel.build(look, chassis.color)
	add_child(_body)
	if look == &"drone":
		_clock = float(start)
		position = _drone_spot()
	else:
		position = loop[start % loop.size()]
		_target = (start + 1) % loop.size()


func advance(delta: float) -> void:
	_clock += delta
	if look == &"drone":
		var next: Vector3 = _drone_spot()
		_face(Vector2(next.x - position.x, next.z - position.z), delta)
		position = next
	else:
		var goal: Vector3 = _loop[_target]
		var to_goal: Vector3 = goal - position
		to_goal.y = 0.0
		if to_goal.length() < 0.05:
			_target = (_target + 1) % _loop.size()
		else:
			position += to_goal.normalized() * minf(_speed * delta, to_goal.length())
			_face(Vector2(to_goal.x, to_goal.z), delta)
	RobotMotion.animate(_body, look, _clock, _speed * 1.4)


func _drone_spot() -> Vector3:
	var angle: float = _clock * _speed / DRONE_RADIUS
	return DRONE_CENTER + Vector3(cos(angle) * DRONE_RADIUS, sin(_clock * 1.7) * 0.12, sin(angle) * DRONE_RADIUS)


func _face(motion: Vector2, delta: float) -> void:
	if motion.length_squared() < 0.000001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(motion.x, motion.y), clampf(TURN_SPEED * delta, 0.0, 1.0))
