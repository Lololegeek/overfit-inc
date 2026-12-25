class_name VrHandSkin
extends Node3D
## Le dessin d'une main : une vraie main nue et sa manche de sweat
## (`make_hands.py`), dont chaque os est posé sur une articulation de la main
## suivie. Marche avec toute pose de `VrHandPose` : suivi des mains, manette,
## main refermée sur le volant.

const MODELS: Array[String] = ["res://assets/models/vr/hand_left.glb", "res://assets/models/vr/hand_right.glb"]
## Articulations de chaque doigt, de la base au bout (ordre d'OpenXR).
const CHAINS: Array[Vector2i] = [Vector2i(2, 5), Vector2i(6, 10), Vector2i(11, 15), Vector2i(16, 20), Vector2i(21, 25)]
const BONE_NAME: String = "J%02d"
const MAX_STRETCH: float = 1.5

## Main au repos du modèle, par côté.
static var _rest: Array[VrHandPose] = [null, null]
## Le poignet tel qu'il est dessiné : y vers le dos de la main, z vers le coude.
var cuff: Transform3D = Transform3D.IDENTITY
var _skeleton: Skeleton3D = null
var _bones: PackedInt32Array = PackedInt32Array()
var _turns: Array[Basis] = []
## Pose reçue avant d'entrer en scène : un squelette hors scène ne bouge pas.
var _waiting: VrHandPose = null


func _init() -> void:
	name = "Skin"


func _ready() -> void:
	if _waiting != null:
		draw(_waiting)
		_waiting = null


func draw(pose: VrHandPose) -> void:
	if not is_node_ready():
		_waiting = pose
		return
	if _skeleton == null:
		_build(pose.side)
	var rest: VrHandPose = _rest[pose.side]
	var wrist: Vector3 = pose.joints[VrHandPose.WRIST]
	var size: float = wrist.distance_to(pose.joints[VrHandPose.MIDDLE_KNUCKLE]) \
			/ rest.joints[VrHandPose.WRIST].distance_to(rest.joints[VrHandPose.MIDDLE_KNUCKLE])
	var now: Basis = pose.frame().basis
	var before: Basis = rest.frame().basis
	cuff = Transform3D(now * before.inverse() * Basis.from_scale(Vector3.ONE * size), wrist)
	_place(VrHandPose.WRIST, wrist, cuff.basis)
	for chain: Vector2i in CHAINS:
		# Chaque phalange suit la précédente, puis pivote au plus court vers sa
		# direction : elle ne vrille jamais, pouce compris.
		var turn: Basis = now * before.inverse()
		for joint: int in range(chain.x, chain.y):
			var bone: Vector3 = pose.joints[joint + 1] - pose.joints[joint]
			var bone_rest: Vector3 = rest.joints[joint + 1] - rest.joints[joint]
			var length: float = maxf(bone.length(), 0.001)
			var way: Vector3 = bone / length
			var way_rest: Vector3 = bone_rest.normalized()
			turn = (_arc((turn * way_rest).normalized(), way) * turn).orthonormalized()
			# La phalange s'allonge ou se tasse à la taille de la vraie main.
			var stretch: float = clampf(length / (bone_rest.length() * size), 1.0 / MAX_STRETCH, MAX_STRETCH) - 1.0
			var shape: Basis = Basis(Vector3.RIGHT + way_rest * way_rest.x * stretch, Vector3.UP + way_rest * way_rest.y * stretch,
					Vector3.BACK + way_rest * way_rest.z * stretch).scaled(Vector3.ONE * size)
			_place(joint, pose.joints[joint], turn * shape)


func _place(joint: int, at: Vector3, turn: Basis) -> void:
	_skeleton.set_bone_pose(_bones[joint], Transform3D(turn * _turns[joint], at))


static func _arc(from: Vector3, to: Vector3) -> Basis:
	return Basis(Quaternion(from, to)) if from.dot(to) > -0.999 else Basis.IDENTITY


func _build(side: int) -> void:
	var model: Node3D = (load(MODELS[side]) as PackedScene).instantiate() as Node3D
	add_child(model)
	PropMaterials.dress(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for joint: int in VrHandPose.COUNT:
		var bone: int = _skeleton.find_bone(BONE_NAME % joint)
		_bones.append(bone)
		_turns.append(_skeleton.get_bone_global_rest(bone).basis)
	if _rest[side] == null:
		var rest: VrHandPose = VrHandPose.new(side)
		for joint: int in VrHandPose.COUNT:
			rest.joints[joint] = _skeleton.get_bone_global_rest(_bones[joint]).origin
		_rest[side] = rest
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var drawn: MeshInstance3D = node as MeshInstance3D
		drawn.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
