class_name FirstPersonPlayer
extends CharacterBody3D
## Joueur à la première personne : déplacement au clavier (ou au joystick
## tactile), regard à la souris (ou au doigt),
## visée des Interactable et activation avec E. Peut s'asseoir (la caméra rejoint
## un point de vue) et être verrouillé pendant le sommeil ou un menu.

signal focus_changed(prompt: String)
## Le joueur vient d'être déplacé d'un coup (porte, sortie de voiture).
signal teleported

enum State { WALKING, SEATED, LOCKED, DRIVING }

const WALK_SPEED: float = 2.4
const SPRINT_SPEED: float = 4.2
const ACCELERATION: float = 14.0
const FRICTION: float = 12.0
const MAX_PITCH_DEGREES: float = 85.0
const SIT_DURATION: float = 0.6
const BOB_FREQUENCY: float = 9.0
const BOB_AMPLITUDE: float = 0.025
## Frames ignorées après une capture de souris : le recentrage du curseur produit
## un grand déplacement parasite qui ferait tourner la tête.
const MOUSE_SETTLE_FRAMES: int = 3

@export var mouse_sensitivity: float = 0.0022

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera
@onready var _ray: RayCast3D = $Head/Camera/InteractRay

var _state: State = State.WALKING
var _focused: Interactable = null
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _bob_time: float = 0.0
var _camera_rest: Vector3 = Vector3.ZERO
var _tween: Tween = null
var _anchor: Node3D = null
var _look_enabled_frame: int = 0
var _saved_layers: Vector2i = Vector2i(1, 1)
## Main du joueur : ramasser et lancer les objets libres.
var grabber: PropGrabber = PropGrabber.new()
var footsteps: PlayerFootsteps = PlayerFootsteps.new()


func _ready() -> void:
	_camera_rest = _camera.position
	_ray.add_exception(self)
	collision_mask |= LooseProp.LAYER
	grabber.setup(self, _camera)
	add_child(grabber)
	add_child(footsteps)
	grabber.held_changed.connect(func(prompt: String) -> void:
		focus_changed.emit(prompt if not prompt.is_empty() else (_focused.prompt if _focused != null else "")))


func state() -> State:
	return _state


func is_walking() -> bool:
	return _state == State.WALKING


## Au volant : le corps disparaît et ne bloque plus rien, la caméra de la
## voiture prend le relais.
func is_driving() -> bool:
	return _state == State.DRIVING


func set_driving(value: bool) -> void:
	if value and _state == State.WALKING:
		grabber.drop()
		_state = State.DRIVING
		_set_focus(null)
		velocity = Vector3.ZERO
		visible = false
		_saved_layers = Vector2i(collision_layer, collision_mask)
		collision_layer = 0
		collision_mask = 0
	elif not value and _state == State.DRIVING:
		_state = State.WALKING
		visible = true
		collision_layer = _saved_layers.x
		collision_mask = _saved_layers.y
		make_camera_current()


func make_camera_current() -> void:
	_camera.make_current()


## En VR, la tête du joueur est celle du casque : le corps se tourne vers là où
## il regarde et la caméra du jeu (visée, son, ce que voient les passants) suit.
func see_through(headset: Transform3D) -> void:
	if _state != State.DRIVING:
		var ahead: Vector3 = -headset.basis.z
		if absf(ahead.y) < 0.9:
			rotation.y = atan2(-ahead.x, -ahead.z)
	_camera.global_transform = headset


## Déplace le joueur d'un coup (passage d'une porte) et l'oriente : `yaw`
## en radians, 0 regarde vers -z.
func teleport(target: Vector3, yaw: float) -> void:
	grabber.drop()
	global_position = target
	rotation.y = yaw
	_head.rotation.x = 0.0
	velocity = Vector3.ZERO
	teleported.emit()


## À appeler quand la souris vient d'être capturée.
func notify_mouse_captured() -> void:
	_look_enabled_frame = Engine.get_process_frames() + MOUSE_SETTLE_FRAMES


## Verrouille ou rend les commandes (menus, sommeil). Sans effet assis.
func set_locked(locked: bool) -> void:
	if locked and _state == State.WALKING:
		_state = State.LOCKED
		_set_focus(null)
	elif not locked and _state == State.LOCKED:
		_state = State.WALKING


## Place la caméra sur `anchor` (point de vue assis) avec une transition.
func sit_at(anchor: Node3D) -> void:
	if _state != State.WALKING:
		return
	_state = State.SEATED
	_anchor = anchor
	_set_focus(null)
	var start: Transform3D = _camera.global_transform
	_camera.top_level = true
	_camera.global_transform = start
	_animate_camera_to(anchor.global_transform)


## Point de vue où le joueur est assis.
func seat_anchor() -> Node3D:
	return _anchor if _state == State.SEATED else null


## Relève le joueur : la caméra revient dans la tête.
func stand_up() -> void:
	if _state != State.SEATED:
		return
	_animate_camera_to(_head.global_transform * Transform3D(Basis.IDENTITY, _camera_rest))
	_tween.finished.connect(_on_stood_up, CONNECT_ONE_SHOT)


func _on_stood_up() -> void:
	_camera.top_level = false
	_camera.transform = Transform3D(Basis.IDENTITY, _camera_rest)
	_state = State.WALKING


func _animate_camera_to(target: Transform3D) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_camera, "global_transform", target, SIT_DURATION)


## Tourne la tête d'un déplacement en pixels d'écran (souris ou doigt).
func look(relative: Vector2) -> void:
	if _state != State.WALKING:
		return
	rotate_y(-relative.x * mouse_sensitivity)
	var pitch: float = _head.rotation.x - relative.y * mouse_sensitivity
	_head.rotation.x = clampf(pitch, deg_to_rad(-MAX_PITCH_DEGREES), deg_to_rad(MAX_PITCH_DEGREES))


func _unhandled_input(event: InputEvent) -> void:
	if _state != State.WALKING:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		# Les mouvements de souris simulés depuis un doigt passent par les
		# commandes tactiles, pas par ici.
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or motion.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if Engine.get_process_frames() < _look_enabled_frame:
			return
		look(motion.screen_relative)
		return
	if event.is_action_pressed(InputActions.INTERACT) and grabber.is_holding():
		get_viewport().set_input_as_handled()
		grabber.throw()
		return
	if event.is_action_pressed(InputActions.INTERACT) and _focused != null:
		get_viewport().set_input_as_handled()
		_focused.interact()


func _physics_process(delta: float) -> void:
	if _state == State.DRIVING:
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var wish: Vector3 = Vector3.ZERO
	if _state == State.WALKING:
		var input: Vector2 = Input.get_vector(InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT,
				InputActions.MOVE_FORWARD, InputActions.MOVE_BACK)
		var speed: float = SPRINT_SPEED if Input.is_action_pressed(InputActions.SPRINT) else WALK_SPEED
		wish = (transform.basis * Vector3(input.x, 0.0, input.y)) * speed
	var horizontal: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var rate: float = ACCELERATION if wish != Vector3.ZERO else FRICTION
	horizontal = horizontal.move_toward(wish, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()
	_push_bodies()
	_update_head_bob(delta, horizontal.length())
	var moved: Vector3 = get_real_velocity()
	footsteps.advance(Vector2(moved.x, moved.z).length() * delta, _state == State.WALKING and is_on_floor())
	if _state == State.WALKING:
		_update_focus()


## En marchant dans un objet libre, on le bouscule un peu.
func _push_bodies() -> void:
	for index: int in get_slide_collision_count():
		var hit: KinematicCollision3D = get_slide_collision(index)
		var body: RigidBody3D = hit.get_collider() as RigidBody3D
		if body != null and body != grabber.held:
			body.apply_central_impulse(-hit.get_normal() * minf(body.mass, 6.0) * 0.4)


func _update_head_bob(delta: float, speed: float) -> void:
	if _camera.top_level:
		return
	if speed > 0.2 and is_on_floor():
		_bob_time += delta * BOB_FREQUENCY * (speed / WALK_SPEED)
		_camera.position = _camera_rest + Vector3(0.0, sin(_bob_time) * BOB_AMPLITUDE * minf(speed / WALK_SPEED, 1.5), 0.0)
	else:
		_camera.position = _camera.position.lerp(_camera_rest, minf(1.0, delta * 10.0))


func _update_focus() -> void:
	if grabber.is_holding():
		return
	var target: Interactable = null
	if _ray.is_colliding():
		target = _ray.get_collider() as Interactable
	_set_focus(target)


func _set_focus(target: Interactable) -> void:
	if target == _focused:
		return
	_focused = target
	focus_changed.emit(target.prompt if target != null else "")
