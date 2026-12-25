class_name OverfitCar
extends CharacterBody3D
## La voiture de la boîte, une citadine violette pas très aérodynamique. On
## monte avec E, on conduit avec les touches de déplacement (ou le joystick),
## on descend avec E, on klaxonne avec H, on passe de la vue du conducteur à la
## vue de derrière avec V. La physique (pneus, poids, freins) est dans
## CarPhysics ; ici, la caisse penche dans les virages et aux freinages, la
## caméra extérieure suit en souplesse, et le moteur monte dans les tours.

signal crashed(speed_kmh: int)
## Quelqu'un est tombé d'un toit sur la voiture garée.
signal dented(count: int)
signal exit_requested
## On vient de passer dedans (vrai) ou dehors (faux).
signal view_changed(inside: bool)

const BODY_SIZE: Vector3 = Vector3(1.8, 1.3, 3.7)
const WHEEL_SPOTS: Array[Vector3] = [Vector3(-0.82, 0.31, 1.2), Vector3(0.82, 0.31, 1.2),
		Vector3(-0.82, 0.31, -1.2), Vector3(0.82, 0.31, -1.2)]
const CAMERA_OFFSET: Vector3 = Vector3(0.0, 2.6, -6.0)
const CAMERA_LOOK: Vector3 = Vector3(0.0, 1.0, 3.0)
const CRASH_MIN_KMH: int = 15
## Vitesse perdue d'un coup contre un mur pour que ça compte comme un choc (m/s).
const CRASH_MIN_LOSS: float = 3.0
## La caméra rattrape le cap de la voiture avec un peu de retard (par seconde).
const CAMERA_FOLLOW: float = 3.5
const CAMERA_FOV: float = 72.0
const CAMERA_FOV_FAST: float = 10.0
## Inclinaison de la caisse par m/s² d'accélération ressentie (radians).
const BODY_ROLL: float = 0.0085
const BODY_PITCH: float = 0.006
const BODY_TILT_MAX: float = 0.07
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
## Caméra extérieure, derrière la voiture.
var camera: Camera3D
## Conduire à la première personne (le choix du joueur, gardé d'un trajet à l'autre).
var inside: bool = true
var _paint: Color = Color.WHITE
## Construite la première fois qu'on s'assoit.
var _driver_view: DriverView = null
var _wheels: Array[Node3D] = []
var _wheel_spin: float = 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _crash_cooldown: float = 0.0
var _engine: LoopingSound
var dents: int = 0
var _body: Node3D
var _camera_yaw: float = 0.0
var _bumper: CarBumper


static func create(props: PropCatalog, paint: Color) -> OverfitCar:
	var car: OverfitCar = OverfitCar.new()
	car.name = "Car"
	car._paint = paint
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
	car.camera.fov = CAMERA_FOV
	car.add_child(car.camera)
	car._engine = LoopingSound.create(&"engine_loop", true, ENGINE_DB, 30.0)
	car._engine.position = Vector3(0, 0.6, 1.4)
	car._engine.enabled = false
	car.add_child(car._engine)
	car._bumper = CarBumper.create(BODY_SIZE)
	car.add_child(car._bumper)
	car.add_to_group(GROUP)
	return car


func start_driving() -> void:
	driving = true
	# La caméra quitte la caisse : elle suit en souplesse au lieu d'être vissée.
	camera.top_level = true
	_camera_yaw = global_rotation.y
	_follow_camera(1.0)
	_show_view()
	_engine.set_enabled(true)


func stop_driving() -> void:
	driving = false
	physics.stop()
	_show_view()
	camera.top_level = false
	camera.transform = Transform3D(Basis.looking_at(CAMERA_LOOK - CAMERA_OFFSET, Vector3.UP), CAMERA_OFFSET)
	if _body != null:
		_body.rotation = Vector3.ZERO
	_engine.set_enabled(false)


## Passe de la place du conducteur à la vue de derrière, et retour.
func toggle_view() -> void:
	inside = not inside
	if driving:
		_show_view()
		view_changed.emit(inside)


## Vue du conducteur, ou null tant qu'on ne s'est pas assis.
## L'heure du jeu, lue à la montre du conducteur.
func show_time(hours: float) -> void:
	if _driver_view != null:
		_driver_view.body.show_time(hours)


func driver_view() -> DriverView:
	return _driver_view


## Peinture de la carrosserie, reprise par le capot vu de l'intérieur.
func paint() -> Color:
	return _paint


## Tourne la tête du conducteur (souris ou doigt).
func look(relative: Vector2) -> void:
	if driving and controls_enabled and _driver_view != null and inside:
		_driver_view.look(relative)


## Dans le casque, VrDrive installe son propre habitacle : rien à montrer ici.
func _show_view() -> void:
	if VrMode.active:
		return
	var from_inside: bool = driving and inside
	if from_inside and _driver_view == null:
		_driver_view = DriverView.create(_paint)
		add_child(_driver_view)
	if _driver_view != null:
		_driver_view.set_shown(from_inside)
	show_shell(not from_inside)
	if driving and not inside:
		camera.make_current()
	elif camera.is_current():
		camera.clear_current(false)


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


func body() -> Node3D:
	return _body


## Carrosserie et roues : l'habitacle les remplace quand on est dedans.
func show_shell(shown: bool) -> void:
	if _body != null:
		_body.visible = shown
	for wheel: Node3D in _wheels:
		wheel.visible = shown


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
	elif driving and controls_enabled and event.is_action_pressed(InputActions.CAR_VIEW):
		get_viewport().set_input_as_handled()
		toggle_view()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		look((event as InputEventMouseMotion).screen_relative)


func _physics_process(delta: float) -> void:
	var throttle: float = 0.0
	var steer: float = 0.0
	if driving and controls_enabled:
		# Deux axes indépendants (pas un vecteur borné) : au joystick tactile,
		# pousser en diagonale braque sans couper l'accélérateur.
		throttle = Input.get_axis(InputActions.MOVE_BACK, InputActions.MOVE_FORWARD)
		steer = Input.get_axis(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT)
	drive(throttle, steer, delta)


## Un pas de conduite (appelé chaque image physique, et par les tests).
func drive(throttle: float, steer: float, delta: float) -> void:
	rotate_y(physics.step(throttle, steer, delta))
	var planar: Vector3 = global_transform.basis * physics.local_velocity()
	velocity.x = planar.x
	velocity.z = planar.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	var before: int = physics.kmh()
	move_and_slide()
	_bumper.push(velocity)
	_crash_cooldown = maxf(0.0, _crash_cooldown - delta)
	if is_on_wall():
		# On garde ce que le mur laisse : la voiture glisse le long au lieu de
		# rebondir en arrière.
		var kept: Vector3 = global_transform.basis.inverse() * get_real_velocity()
		var lost: float = physics.collide(Vector3(kept.x, 0.0, kept.z))
		if before >= CRASH_MIN_KMH and lost >= CRASH_MIN_LOSS and _crash_cooldown <= 0.0:
			_crash_cooldown = 1.5
			if _driver_view != null:
				_driver_view.jolt()
			crashed.emit(before)
	_spin_wheels(delta)
	_sway(delta)
	if driving:
		_follow_camera(delta)
		if _driver_view != null and inside:
			_driver_view.advance(physics, delta)
		_engine.set_pitch(ENGINE_IDLE_PITCH + absf(physics.kmh()) * ENGINE_PITCH_PER_KMH)


## La caisse penche vers l'extérieur des virages, pique du nez au freinage et
## se cabre un peu à l'accélération.
func _sway(delta: float) -> void:
	if _body == null:
		return
	var roll: float = clampf(physics.felt.x * BODY_ROLL, -BODY_TILT_MAX, BODY_TILT_MAX)
	var pitch: float = clampf(-physics.felt.y * BODY_PITCH, -BODY_TILT_MAX, BODY_TILT_MAX)
	var smooth: float = 1.0 - exp(-10.0 * delta)
	_body.rotation.z = lerpf(_body.rotation.z, roll, smooth)
	_body.rotation.x = lerpf(_body.rotation.x, pitch, smooth)


## Caméra de poursuite : même distance, mais le cap rattrape celui de la
## voiture avec un temps de retard, et l'angle de vue s'ouvre avec la vitesse.
func _follow_camera(delta: float) -> void:
	_camera_yaw = lerp_angle(_camera_yaw, global_rotation.y, 1.0 - exp(-CAMERA_FOLLOW * delta))
	var heading: Basis = Basis(Vector3.UP, _camera_yaw)
	var origin: Vector3 = global_position + heading * CAMERA_OFFSET
	var target: Vector3 = global_position + heading * CAMERA_LOOK
	camera.global_transform = Transform3D(Basis.looking_at(target - origin, Vector3.UP), origin)
	var fast: float = clampf(absf(physics.speed) / CarPhysics.MAX_SPEED, 0.0, 1.0)
	camera.fov = CAMERA_FOV + CAMERA_FOV_FAST * fast


func _spin_wheels(delta: float) -> void:
	_wheel_spin += physics.speed * delta / 0.31
	for index: int in _wheels.size():
		var wheel: Node3D = _wheels[index]
		var yaw: float = physics.steer_angle if index < 2 else 0.0
		wheel.rotation = Vector3(_wheel_spin, yaw, 0.0)
