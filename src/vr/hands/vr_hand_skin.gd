class_name VrHandSkin
extends Node3D
## Le dessin d'une main : un gant d'assembleur d'une seule peau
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
	_place(VrHandPose.WRIST, wrist, now * before.inverse() * Basis.from_scale(Vector3.ONE * size))
	for chain: Vector2i in CHAINS:
		# Le repère se propage d'une phalange à la suivante sans vriller.
		var turn_now: Basis = now
		var turn_before: Basis = before
		var ahead_now: Vector3 = -now.z
		var ahead_before: Vector3 = -before.z
		for joint: int in range(chain.x, chain.y):
			var bone: Vector3 = pose.joints[joint + 1] - pose.joints[joint]
			var bone_rest: Vector3 = rest.joints[joint + 1] - rest.joints[joint]
			var length: float = maxf(bone.length(), 0.001)
			var way: Vector3 = bone / length
			var way_rest: Vector3 = bone_rest.normalized()
			turn_now = _arc(ahead_now, way) * turn_now
			turn_before = _arc(ahead_before, way_rest) * turn_before
			ahead_now = way
			ahead_before = way_rest
			# La phalange s'allonge ou se tasse à la taille de la vraie main.
			var stretch: float = clampf(length / (bone_rest.length() * size), 1.0 / MAX_STRETCH, MAX_STRETCH) - 1.0
			var shape: Basis = Basis(Vector3.RIGHT + way_rest * way_rest.x * stretch, Vector3.UP + way_rest * way_rest.y * stretch,
					Vector3.BACK + way_rest * way_rest.z * stretch).scaled(Vector3.ONE * size)
			_place(joint, pose.joints[joint], turn_now * turn_before.inverse() * shape)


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
		var glove: MeshInstance3D = node as MeshInstance3D
		glove.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
		glove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
