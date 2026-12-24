class_name VrGrabber
extends Node
## Ramasser les objets libres du monde à pleines mains : on pince ou on serre,
## l'objet suit la main (sans traverser les murs), et on le lance d'un vrai geste.

const REACH: float = 0.09
const FOLLOW: float = 22.0
const MAX_SPEED: float = 9.0
const THROW: float = 1.35
const SHOVE_SPEED: float = 3.0

var _rig: VrRig
var _held: Dictionary[int, LooseProp] = {}
var _offset: Dictionary[int, Transform3D] = {}


func setup(rig: VrRig) -> void:
	name = "Grabber"
	_rig = rig


func held(hand: VrHand) -> LooseProp:
	var prop: LooseProp = _held.get(hand.side)
	return prop if is_instance_valid(prop) else null


## Objet libre à portée de doigts, ou null.
func near(hand: VrHand) -> LooseProp:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = REACH
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, hand.pinch_point())
	query.collision_mask = LooseProp.LAYER
	for hit: Dictionary in _rig.get_world_3d().direct_space_state.intersect_shape(query, 4):
		if hit["collider"] is LooseProp:
			return hit["collider"] as LooseProp
	return null


## Prend l'objet. `reeled` : attrapé de loin, il vient se loger dans la main.
func take(hand: VrHand, prop: LooseProp, reeled: bool) -> bool:
	if prop == null or not hand.is_free() or _held.values().has(prop):
		return false
	if not prop.can_carry():
		var push: Vector3 = hand.aim_direction()
		push.y = 0.0
		prop.apply_central_impulse(push.normalized() * SHOVE_SPEED * prop.mass)
		hand.pulse(0.7, 0.08)
		return false
	hand.busy = self
	_held[hand.side] = prop
	prop.gravity_scale = 0.0
	prop.can_sleep = false
	if _rig.player != null:
		prop.add_collision_exception_with(_rig.player)
	if reeled:
		var box: AABB = LooseProp.visual_bounds(prop.get_child(0) as Node3D)
		var turn: Basis = hand.frame().basis.inverse() * prop.global_basis
		_offset[hand.side] = Transform3D(turn, turn * -box.get_center() + Vector3(0, 0, -box.get_longest_axis_size() * 0.3))
	else:
		_offset[hand.side] = hand.hold_frame().affine_inverse() * prop.global_transform
	hand.pulse()
	return true


func drop(hand: VrHand) -> void:
	var prop: LooseProp = held(hand)
	_held.erase(hand.side)
	if hand.busy == self:
		hand.busy = null
	if prop == null:
		return
	prop.gravity_scale = 1.0
	prop.can_sleep = true
	prop.linear_velocity = hand.velocity() * THROW
	if _rig.player != null:
		prop.remove_collision_exception_with(_rig.player)


func drop_all() -> void:
	for hand: VrHand in _rig.hands:
		if hand.busy == self:
			drop(hand)


func _physics_process(_delta: float) -> void:
	for hand: VrHand in _rig.hands:
		if hand.busy != self:
			continue
		var prop: LooseProp = held(hand)
		if prop == null or not hand.grab.held:
			drop(hand)
			continue
		var wanted: Transform3D = hand.hold_frame() * _offset[hand.side]
		prop.linear_velocity = ((wanted.origin - prop.global_position) * FOLLOW).limit_length(MAX_SPEED)
		var spin: Quaternion = wanted.basis.get_rotation_quaternion() * prop.global_basis.get_rotation_quaternion().inverse()
		if spin.w < 0.0:
			spin = -spin
		var angle: float = spin.get_angle()
		prop.angular_velocity = spin.get_axis() * angle * FOLLOW if angle > 0.01 else Vector3.ZERO
