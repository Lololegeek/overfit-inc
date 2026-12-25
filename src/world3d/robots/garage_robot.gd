class_name GarageRobot
extends Node3D
## Un robot de l'atelier qui fait sa ronde dans le garage : les robots au sol
## suivent une boucle dans la partie libre de la pièce, le drone tourne en
## rond sous le plafond. Décor seulement (pas de collision). Repère : le garage.

const TURN_SPEED: float = 4.0
const DRONE_ALTITUDE: float = 1.85
const DRONE_CENTER: Vector3 = Vector3(0.0, DRONE_ALTITUDE, -0.7)
const DRONE_RADIUS: float = 1.2
## Le robot dit une phrase quand le joueur passe près de lui (et s'arrête).
const TALK_DISTANCE: float = 1.6
const TALK_TIME: float = 4.0
const TALK_COOLDOWN: float = 16.0

var look: StringName = &"wheels"
var _loop: PackedVector3Array
var _target: int = 1
var _speed: float = 0.5
var _clock: float = 0.0
var _body: Node3D
## Ce qui répond aux gestes du joueur ; null sans catalogue de réactions.
var reactive: Reactive = null
var _bubble: SpeechBubble
var _lines: PackedStringArray = []
var _line_name: String = ""
var _talk_timer: float = 0.0
var _cooldown: float = 0.0


func setup(chassis: RobotChassis, loop: PackedVector3Array, start: int, speed: float,
		line_name: String = "", lines: PackedStringArray = []) -> void:
	name = "GarageRobot"
	_line_name = line_name
	_lines = lines
	look = chassis.look
	_loop = loop
	_speed = speed
	_body = RobotModel.build(look, chassis.color)
	add_child(_body)
	_bubble = SpeechLabel.make(RobotModel.height(look) + 0.15)
	add_child(_bubble)
	if look == &"drone":
		_clock = float(start)
		position = _drone_spot()
	else:
		position = loop[start % loop.size()]
		_target = (start + 1) % loop.size()


## Le fait réagir aux gestes du joueur ; à appeler après setup().
func make_reactive(catalog: ReactionCatalog) -> void:
	if catalog == null:
		return
	reactive = Reactive.for_robot(catalog, _bubble, RobotModel.height(look), RobotModel.radius(look))
	add_child(reactive)


func advance(delta: float, viewer: Vector3 = Vector3(INF, 0, INF)) -> void:
	_clock += delta
	if reactive != null and reactive.is_busy():
		# Il reprendra sa route sans enchaîner sur sa phrase habituelle.
		_talk_timer = 0.0
		_cooldown = TALK_COOLDOWN
		RobotMotion.animate(_body, look, _clock, _speed, true)
		return
	if _talk(delta, viewer):
		RobotMotion.animate(_body, look, _clock, _speed * 1.4, true)
		return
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


## Vrai tant que le robot parle (il s'arrête pour ça, sauf le drone).
func _talk(delta: float, viewer: Vector3) -> bool:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _talk_timer > 0.0:
		_talk_timer -= delta
		if _talk_timer <= 0.0:
			_bubble.say("")
		return look != &"drone" and _talk_timer > 0.0
	var reach: float = TALK_DISTANCE + (1.2 if look == &"drone" else 0.0)
	if _cooldown <= 0.0 and not _lines.is_empty() and Vector2(viewer.x - position.x, viewer.z - position.z).length() < reach:
		_cooldown = TALK_COOLDOWN
		_talk_timer = TALK_TIME
		_bubble.say("« %s » : %s" % [_line_name, _lines[randi() % _lines.size()]])
		return look != &"drone"
	return false


func spoken() -> String:
	return _bubble.text if _bubble != null else ""


func _drone_spot() -> Vector3:
	var angle: float = _clock * _speed / DRONE_RADIUS
	return DRONE_CENTER + Vector3(cos(angle) * DRONE_RADIUS, sin(_clock * 1.7) * 0.12, sin(angle) * DRONE_RADIUS)


func _face(motion: Vector2, delta: float) -> void:
	if motion.length_squared() < 0.000001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(motion.x, motion.y), clampf(TURN_SPEED * delta, 0.0, 1.0))
