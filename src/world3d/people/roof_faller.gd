class_name RoofFaller
extends Node3D
## Quelqu'un au bord d'un toit : il crie quelque chose, saute, tombe en
## agitant les bras, s'écrase sur le trottoir, reste par terre, se relève
## (sa chute à l'envers) en lâchant une réplique, puis s'en va comme si de
## rien n'était. Repère : celui de la rue.

enum Stage { PERCH, LEAP, FALL, LIE, GET_UP, LEAVE, DONE }

const GRAVITY: float = 9.8
const HOP_SPEED: float = 1.6
const PERCH_TIME: float = 1.8
const LEAP_TIME: float = 0.35
const LIE_TIME: float = 2.6
const LEAVE_TIME: float = 4.0
const GET_UP_MAX: float = 4.0
const WALK_SPEED: float = 1.3
const LABEL_HEIGHT: float = 2.25
const STREET_LEVEL: float = 0.05

var stage: Stage = Stage.PERCH
## Voiture sur laquelle il atterrit (null : le trottoir).
var target_car: OverfitCar
var _spot: RoofFallPlan.Spot
var _velocity: Vector3 = Vector3.ZERO
var _timer: float = 0.0
var _body: Node3D
var _player: AnimationPlayer
var _label: SpeechBubble
var _line: String


## Prépare la chute ; `shout` est crié avant de sauter, `line` dit en se relevant.
func setup(look: PersonLook, spot: RoofFallPlan.Spot, shout: String, line: String) -> void:
	_spot = spot
	_line = line
	name = "RoofFaller"
	position = spot.top
	var away: Vector3 = Vector3(spot.ground.x - spot.top.x, 0.0, spot.ground.z - spot.top.z)
	rotation.y = atan2(away.x, away.z)
	_body = PersonBuilder.build(look, &"Idle_Talking", false)
	add_child(_body)
	_player = PersonBuilder.animation_player(_body)
	_label = SpeechLabel.make(LABEL_HEIGHT, shout)
	add_child(_label)


func _process(delta: float) -> void:
	advance(delta)


## Avance l'histoire de `delta` secondes (appelé chaque image).
func advance(delta: float) -> void:
	_timer += delta
	match stage:
		Stage.PERCH:
			if _timer >= PERCH_TIME:
				_enter(Stage.LEAP, &"Jump_Start")
		Stage.LEAP:
			if _timer >= LEAP_TIME:
				_velocity = _launch_velocity()
				_label.say("")
				SoundLibrary.play_at(self, &"scream", Vector3(0, 1.6, 0), -2.0, 60.0)
				_enter(Stage.FALL, &"Jump")
		Stage.FALL:
			_velocity.y -= GRAVITY * delta
			position += _velocity * delta
			if position.y <= _spot.ground.y:
				position = _spot.ground
				var street: Node3D = get_parent_node_3d()
				if street != null:
					SoundLibrary.play_at(street, &"thud", position, 0.0, 40.0)
				if is_instance_valid(target_car):
					target_car.take_hit()
				_enter(Stage.LIE, &"Death01")
		Stage.LIE:
			if _timer >= LIE_TIME:
				_label.say(_line)
				_enter(Stage.GET_UP, &"")
				_play_backwards(&"Death01")
		Stage.GET_UP:
			# Hors écran l'animation est en pause : on n'attend pas indéfiniment.
			if _player == null or not _player.is_playing() or _timer >= GET_UP_MAX:
				# Il repart le long du trottoir, pas sous les voitures.
				rotation.y += PI * 0.5
				_enter(Stage.LEAVE, &"Walk")
		Stage.LEAVE:
			position += Basis(Vector3.UP, rotation.y).z * WALK_SPEED * delta
			# Descendu du toit de la voiture, il retombe sur la chaussée.
			position.y = move_toward(position.y, STREET_LEVEL, GRAVITY * 0.4 * delta)
			if _timer >= LEAVE_TIME:
				stage = Stage.DONE
				queue_free()


## Vitesse au saut : un petit bond, puis assez d'élan vers la rue pour
## atterrir sur le point prévu.
func _launch_velocity() -> Vector3:
	var height: float = _spot.top.y - _spot.ground.y
	var time: float = (HOP_SPEED + sqrt(HOP_SPEED * HOP_SPEED + 2.0 * GRAVITY * height)) / GRAVITY
	var flat: Vector3 = Vector3(_spot.ground.x - _spot.top.x, 0.0, _spot.ground.z - _spot.top.z)
	return flat / time + Vector3(0, HOP_SPEED, 0)


func _enter(next: Stage, animation: StringName) -> void:
	stage = next
	_timer = 0.0
	if _player != null and animation != &"":
		PersonBuilder.play(_player, animation, 0.0)


func _play_backwards(animation: StringName) -> void:
	if _player != null and _player.has_animation(animation):
		_player.play_backwards(animation)
