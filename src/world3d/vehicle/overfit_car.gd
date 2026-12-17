class_name OverfitCar
extends CharacterBody3D
## La voiture de la boîte, une citadine violette pas très aérodynamique. On
## monte avec E, on conduit avec les touches de déplacement (ou le joystick),
## on descend avec E, on klaxonne avec H. La caméra suit derrière ; le moteur
## tourne tant qu'on conduit et monte dans les tours avec la vitesse.

signal crashed(speed_kmh: int)
## Quelqu'un est tombé d'un toit sur la voiture garée.
signal dented(count: int)
signal exit_requested

const BODY_SIZE: Vector3 = Vector3(1.8, 1.3, 3.7)
const WHEEL_SPOTS: Array[Vector3] = [Vector3(-0.82, 0.31, 1.2), Vector3(0.82, 0.31, 1.2),
		Vector3(-0.82, 0.31, -1.2), Vector3(0.82, 0.31, -1.2)]
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 2.6, -6.0)
const CAMERA_LOOK: Vector3 = Vector3(0.0, 1.0, 3.0)
const CRASH_MIN_KMH: int = 15
const EXIT_OFFSET: Vector3 = Vector3(-1.9, 0.1, 0.0)
const DRIVE_ACTION: StringName = &"drive_car"
const GROUP: StringName = &"overfit_car"
## Hauteur du toit, où atterrissent les gens qui tombent dessus.
const ROOF_HEIGHT: float = 1.32
## Chaque bosse tasse un peu la carrosserie, jusqu'à cette limite.
const DENT_SQUASH: float = 0.05
const MIN_BODY_SCALE: float = 0.8
const ENGINE_DB: float = -10.0
## Hauteur du moteur au ralenti, et ce qu'elle gagne par km/h.
const ENGINE_IDLE_PITCH: float = 0.8
const ENGINE_PITCH_PER_KMH: float = 0.022

var physics: CarPhysics = CarPhysics.new()
var driving: bool = false
## Faux pendant un menu : la voiture roule encore sur son élan mais ne lit
## plus les commandes.
var controls_enabled: bool = true
var camera: Camera3D
var _wheels: Array[Node3D] = []
var _wheel_spin: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _crash_cooldown: float = 0.0
var _engine: LoopingSound
var dents: int = 0
var _body: Node3D


static func create(props: PropCatalog, paint: Color) -> OverfitCar:
	var car: OverfitCar = OverfitCar.new()
	car.name = "Car"
	var body_prop: PropDef = props.find(&"car_body")
	if body_prop != null:
		var body: Node3D = PropBuilder.build(body_prop, paint, false)
		body.name = "Body"
		car.add_child(body)
		car._body = body
	var wheel_prop: PropDef = props.find(&"wheel")
	for spot: Vector3 in WHEEL_SPOTS:
		var wheel: Node3D = PropBuilder.build(wheel_prop, Color(0, 0, 0, 0), false) if wheel_prop != null else Node3D.new()
		wheel.position = spot
		car.add_child(wheel, true)
		car._wheels.append(wheel)
	var shape: CollisionShape3D = CollisionShape3D.new()
	# Une gélule couchée plutôt qu'une boîte : son dessous arrondi monte sur
	# les bordures de trottoir au lieu de s'y cogner.
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = BODY_SIZE.y * 0.5
	capsule.height = BODY_SIZE.z
	shape.shape = capsule
	shape.rotation_degrees = Vector3(90, 0, 0)
	shape.position = Vector3(0, capsule.radius, 0)
	car.add_child(shape)
	var area: Interactable = SceneKit.interactable(DRIVE_ACTION, "Conduire la voiture",
			Vector3(0, 0.9, 0), BODY_SIZE + Vector3(0.3, 0.2, 0.3))
	area.name = "Drive"
	car.add_child(area)
	car.camera = Camera3D.new()
	car.camera.name = "ChaseCamera"
	car.camera.transform = Transform3D(Basis.looking_at(CAMERA_LOOK - CAMERA_OFFSET, Vector3.UP), CAMERA_OFFSET)
	car.camera.far = 400.0
	car.add_child(car.camera)
	car._engine = LoopingSound.create(&"engine_loop", true, ENGINE_DB, 30.0)
	car._engine.position = Vector3(0, 0.6, 1.4)
	car._engine.enabled = false
	car.add_child(car._engine)
	car.add_to_group(GROUP)
	return car


func start_driving() -> void:
	driving = true
	camera.make_current()
	_engine.set_enabled(true)


func stop_driving() -> void:
	driving = false
	physics.speed = 0.0
	camera.current = false
	_engine.set_enabled(false)


## Point d'arrivée sur le toit (repère du monde).
func roof_point() -> Vector3:
	return global_position + Vector3(0, ROOF_HEIGHT, 0)


## Quelqu'un vient de tomber sur le toit : une bosse de plus et l'alarme.
func take_hit() -> void:
	dents += 1
	if _body != null:
		_body.scale.y = maxf(MIN_BODY_SCALE, _body.scale.y - DENT_SQUASH)
	SoundLibrary.play_at(self, &"car_alarm", Vector3(0, 0.8, 0), -4.0, 45.0)
	dented.emit(dents)


## Remet les bosses d'une sauvegarde, sans alarme ni message.
func set_dents(count: int) -> void:
	dents = maxi(0, count)
	if _body != null:
		_body.scale.y = maxf(MIN_BODY_SCALE, 1.0 - DENT_SQUASH * float(dents))


func honk() -> void:
	SoundLibrary.play_at(self, &"horn", Vector3(0, 0.8, 1.6), -2.0, 50.0)


## Où poser le conducteur quand il descend (côté gauche de la voiture).
func exit_point() -> Vector3:
	return global_transform * EXIT_OFFSET


func kmh() -> int:
	return physics.kmh()


func _unhandled_input(event: InputEvent) -> void:
	if driving and controls_enabled and event.is_action_pressed(InputActions.INTERACT):
		get_viewport().set_input_as_handled()
		exit_requested.emit()
	elif driving and controls_enabled and event.is_action_pressed(InputActions.HORN):
		get_viewport().set_input_as_handled()
		honk()


func _physics_process(delta: float) -> void:
	var throttle: float = 0.0
	var steer: float = 0.0
	if driving and controls_enabled:
		var input: Vector2 = Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
				InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
		throttle = -input.y
		steer = input.x
	drive(throttle, steer, delta)


## Un pas de conduite (appelé chaque image physique, et par les tests).
func drive(throttle: float, steer: float, delta: float) -> void:
	rotate_y(physics.step(throttle, steer, delta))
	var forward: Vector3 = global_transform.basis.z
	velocity.x = forward.x * physics.speed
	velocity.z = forward.z * physics.speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	var before: int = physics.kmh()
	move_and_slide()
	_crash_cooldown = maxf(0.0, _crash_cooldown - delta)
	if is_on_wall() and absf(physics.speed) > 1.0:
		physics.bounce()
		if before >= CRASH_MIN_KMH and _crash_cooldown <= 0.0:
			_crash_cooldown = 1.5
			crashed.emit(before)
	_spin_wheels(steer, delta)
	if driving:
		_engine.set_pitch(ENGINE_IDLE_PITCH + absf(physics.kmh()) * ENGINE_PITCH_PER_KMH)


func _spin_wheels(steer: float, delta: float) -> void:
	_wheel_spin += physics.speed * delta / 0.31
	for index: int in _wheels.size():
		var wheel: Node3D = _wheels[index]
		var yaw: float = -steer * 0.45 if index < 2 else 0.0
		wheel.rotation = Vector3(_wheel_spin, yaw, 0.0)
