class_name PropGrabber
extends Node
## Main du joueur pour les objets libres : il en tient un devant lui (l'objet
## suit la caméra en douceur, sans gravité), puis le lance droit devant. Un
## objet trop lourd n'est pas soulevé : on le pousse d'un coup d'épaule.

signal held_changed(prompt: String)

const HOLD_OFFSET: Vector3 = Vector3(0.0, -0.25, -1.3)
const FOLLOW: float = 14.0
const THROW_SPEED: float = 9.0
const THROW_LIFT: float = 2.0
const SHOVE_SPEED: float = 3.5

var held: LooseProp = null
var _camera: Camera3D
var _player: PhysicsBody3D


func setup(player: PhysicsBody3D, camera: Camera3D) -> void:
	name = "Grabber"
	_player = player
	_camera = camera


func is_holding() -> bool:
	return held != null and is_instance_valid(held)


## Prend l'objet, ou le pousse s'il est trop lourd. Renvoie vrai si on le tient.
func grab(body: LooseProp) -> bool:
	if body == null or is_holding():
		return false
	if not body.can_carry():
		var push: Vector3 = -_camera.global_basis.z
		push.y = 0.0
		body.apply_central_impulse(push.normalized() * SHOVE_SPEED * body.mass)
		return false
	held = body
	held.gravity_scale = 0.0
	held.angular_damp = 6.0
	held.add_collision_exception_with(_player)
	held_changed.emit("Lancer %s" % held.display_name)
	return true


## Lance l'objet tenu droit devant.
func throw() -> void:
	if not is_holding():
		return
	var body: LooseProp = _release()
	body.linear_velocity = -_camera.global_basis.z * THROW_SPEED + Vector3.UP * THROW_LIFT
	body.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4))


## Lâche l'objet sur place (en montant en voiture, en changeant de zone…).
func drop() -> void:
	if is_holding():
		_release()
	held = null


func _release() -> LooseProp:
	var body: LooseProp = held
	held = null
	body.gravity_scale = 1.0
	body.angular_damp = 0.0
	body.remove_collision_exception_with(_player)
	held_changed.emit("")
	return body


func _physics_process(_delta: float) -> void:
	if held != null and not is_instance_valid(held):
		held = null
		held_changed.emit("")
	if not is_holding():
		return
	var target: Vector3 = _camera.global_transform * HOLD_OFFSET
	held.linear_velocity = (target - held.global_position) * FOLLOW
	held.sleeping = false
