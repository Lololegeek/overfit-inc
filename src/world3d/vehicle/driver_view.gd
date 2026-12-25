class_name DriverView
extends Node3D
## La vue du conducteur sur écran : ses yeux dans l'habitacle, ses mains sur le
## volant, la tête qu'on tourne à la souris ou au doigt, et le rétroviseur.
## (Dans le casque, VrDrive fait ce travail avec les vraies mains.)

const SENSITIVITY: float = 0.0022
const MAX_YAW: float = 2.3
const MAX_PITCH: float = 1.1
## Regard au repos : un peu vers le bas, on voit la route et les compteurs.
const REST_PITCH: float = -0.13
const FOV: float = 68.0
const FOV_FAST: float = 6.0
## Tours de volant par radian de braquage des roues.
const WHEEL_RATIO: float = 3.4
## Le regard revient sur la route quand on roule sans bouger la souris.
const IDLE_SECONDS: float = 1.6
const IDLE_MIN_KMH: int = 8
const IDLE_SPEED: float = 2.6
## On regarde un peu vers l'intérieur du virage.
const LEAD: float = 0.35
## Déplacement de la tête par m/s² ressenti (mètres) et sa limite.
const SWAY: float = 0.0042
const SWAY_MAX: float = 0.045
const JOLT: float = 0.05

var camera: Camera3D = Camera3D.new()
var cabin: CarCabin
var body: DriverBody
var _mirror: CarMirror = null
var _look: Vector2 = Vector2.ZERO
var _idle: float = 0.0
var _sway: Vector3 = Vector3.ZERO
var _jolt: float = 0.0
var _turn: float = 0.0


static func create(paint: Color) -> DriverView:
	var view: DriverView = DriverView.new()
	view.name = "DriverView"
	view.cabin = CarCabin.create(paint)
	view.add_child(view.cabin)
	view.body = DriverBody.create()
	view.add_child(view.body)
	view.camera.name = "Eyes"
	view.camera.near = 0.04
	view.camera.far = 400.0
	view.camera.fov = FOV
	view.add_child(view.camera)
	if CarMirror.is_supported():
		view._mirror = CarMirror.new()
		view.add_child(view._mirror)
	view.set_shown(false)
	return view


func set_shown(shown: bool) -> void:
	visible = shown
	if _mirror != null:
		_mirror.enabled = shown
	if shown:
		_look = Vector2.ZERO
		_jolt = 0.0
		_sway = Vector3.ZERO
		camera.make_current()
	elif camera.is_current():
		camera.clear_current(false)


## Tourne la tête d'un déplacement en pixels d'écran.
func look(relative: Vector2) -> void:
	_idle = 0.0
	_look.x = clampf(_look.x - relative.x * SENSITIVITY, -MAX_YAW, MAX_YAW)
	_look.y = clampf(_look.y - relative.y * SENSITIVITY, -MAX_PITCH, MAX_PITCH)


## Où l'on regarde : lacet (positif à gauche) et hauteur, en radians.
func gaze() -> Vector2:
	return _look


## Secousse d'un choc.
func jolt() -> void:
	_jolt = 1.0


func advance(physics: CarPhysics, delta: float) -> void:
	_turn = physics.steer_angle * WHEEL_RATIO
	cabin.turn_wheel(_turn)
	body.hold(_turn)
	cabin.show_speed(physics.kmh(), delta)
	_idle += delta
	if _idle > IDLE_SECONDS and physics.kmh() > IDLE_MIN_KMH:
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-IDLE_SPEED * delta))
	# La tête part à l'opposé de l'accélération, comme le reste du corps.
	var pull: Vector3 = (Vector3(-physics.felt.x, 0.0, -physics.felt.y) * SWAY).limit_length(SWAY_MAX)
	_sway = _sway.lerp(pull, 1.0 - exp(-6.0 * delta))
	_jolt = move_toward(_jolt, 0.0, delta * 2.5)
	var shake: Vector3 = Vector3(sin(_jolt * 41.0), cos(_jolt * 53.0), 0.0) * JOLT * _jolt * _jolt
	var yaw: float = PI + _look.x + physics.steer_angle * LEAD
	camera.transform = Transform3D(Basis.from_euler(Vector3(REST_PITCH + _look.y, yaw, _sway.x * 0.35)), CarCabin.EYES + _sway + shake)
	camera.fov = FOV + FOV_FAST * clampf(absf(physics.speed) / CarPhysics.MAX_SPEED, 0.0, 1.0)
