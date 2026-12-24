class_name AssemblyPart
extends Node3D
## Une pièce manipulable de l'établi : posée en vrac sur le tapis, tenue
## (souris, doigt ou main), ou à sa place dans la machine. Une boîte
## d'interaction permet de la viser ou de l'attraper.

## Couche des pièces de l'établi (visée à la souris et mains en VR).
const LAYER: int = 1 << 6
## Une pièce minuscule (un processeur) reste facile à attraper.
const MIN_GRAB: float = 0.035
const PART_META: StringName = &"assembly_part"

## Emplacement du plan que remplira cette pièce (échangeable avec une jumelle).
var mount_id: StringName
var model: String
var held: bool = false
var placed: bool = false
## Place en vrac sur l'établi.
var home: Transform3D
var _visual: Node3D
var _area: Area3D = Area3D.new()
var _shape: CollisionShape3D = CollisionShape3D.new()
var _tween: Tween = null


func setup(id: StringName, model_path: String, tint: Color) -> void:
	mount_id = id
	name = "Part_%s" % id
	_area.collision_layer = LAYER
	_area.collision_mask = 0
	_area.monitoring = false
	_area.set_meta(PART_META, self)
	_shape.shape = BoxShape3D.new()
	_area.add_child(_shape)
	add_child(_area)
	show_model(model_path, tint)


func show_model(model_path: String, tint: Color) -> void:
	if model == model_path:
		return
	model = model_path
	if _visual != null:
		remove_child(_visual)
		_visual.queue_free()
	_visual = PartModel.create(model_path, tint)
	add_child(_visual)
	var box: AABB = PartModel.bounds(model_path)
	(_shape.shape as BoxShape3D).size = Vector3(maxf(box.size.x, MIN_GRAB), maxf(box.size.y, MIN_GRAB), maxf(box.size.z, MIN_GRAB))
	_shape.position = box.get_center()


func bounds() -> AABB:
	return PartModel.bounds(model)


func center() -> Vector3:
	return global_transform * bounds().get_center()


## Rejoint une pose en douceur (repère du parent).
func glide(target: Transform3D, seconds: float = 0.22) -> void:
	stop()
	if not is_inside_tree() or seconds <= 0.0:
		transform = target
		return
	var from: Transform3D = transform
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_method(func(t: float) -> void: transform = blend(from, target, t), 0.0, 1.0, seconds)


func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## Interpolation qui garde les échelles.
static func blend(from: Transform3D, to: Transform3D, t: float) -> Transform3D:
	var turn: Quaternion = from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), t)
	return Transform3D(Basis(turn).scaled_local(from.basis.get_scale().lerp(to.basis.get_scale(), t)), from.origin.lerp(to.origin, t))


## Pièce touchée par une zone d'interaction, ou null.
static func of(collider: Object) -> AssemblyPart:
	return collider.get_meta(PART_META) as AssemblyPart if collider != null and collider.has_meta(PART_META) else null
