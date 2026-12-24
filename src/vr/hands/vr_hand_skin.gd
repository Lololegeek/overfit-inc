class_name VrHandSkin
extends Node3D
## Le dessin d'une main : un gant de technicien dont chaque phalange est posée
## entre deux articulations. Deux dessins par main (os et articulations), quel
## que soit le nombre de doigts repliés.

const GLOVE: Color = Color(0.72, 0.73, 0.8)
const TIP: Color = Color(0.45, 0.3, 0.95)
const CUFF: Color = Color(0.2, 0.17, 0.34)
## Demi-épaisseurs de la paume (largeur, épaisseur, longueur).
const PALM_SIZE: Vector3 = Vector3(0.04, 0.0165, 0.047)

## Os : articulation de départ, d'arrivée, rayon à chaque bout.
static var _bones: Array[Vector4] = []
var _segments: MultiMesh = MultiMesh.new()
var _knuckles: MultiMesh = MultiMesh.new()
var _sleeve: MultiMesh = MultiMesh.new()


func _init() -> void:
	name = "Skin"
	if _bones.is_empty():
		_list_bones()
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = 1.0
	tube.bottom_radius = 1.0
	tube.height = 1.0
	tube.radial_segments = 14
	tube.rings = 0
	tube.cap_top = true
	tube.cap_bottom = true
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 8
	_fill(_segments, tube, _bones.size(), "Bones")
	_fill(_knuckles, ball, VrHandPose.COUNT + 1, "Knuckles")
	_fill(_sleeve, tube, 2, "Sleeve")
	_sleeve.set_instance_color(0, CUFF)
	_sleeve.set_instance_color(1, TIP)


func draw(pose: VrHandPose) -> void:
	for i: int in _bones.size():
		var from: Vector3 = pose.joints[int(_bones[i].x)]
		var to: Vector3 = pose.joints[int(_bones[i].y)]
		_segments.set_instance_transform(i, _between(from, to, (_bones[i].z + _bones[i].w) * 0.5))
	for i: int in VrHandPose.COUNT:
		var size: float = joint_radius(i)
		_knuckles.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), pose.joints[i]))
	var frame: Transform3D = pose.frame()
	var heart: Vector3 = pose.joints[VrHandPose.WRIST].lerp(pose.joints[VrHandPose.MIDDLE_KNUCKLE], 0.55)
	_knuckles.set_instance_transform(VrHandPose.COUNT, Transform3D(frame.basis.scaled_local(PALM_SIZE), heart))
	# Le poignet et la manchette ferment le gant vers le bras.
	var wrist: Vector3 = pose.joints[VrHandPose.WRIST]
	var back: Vector3 = frame.basis.z
	_sleeve.set_instance_transform(0, _between(wrist - back * 0.004, wrist + back * 0.085, 0.029))
	_sleeve.set_instance_transform(1, _between(wrist + back * 0.062, wrist + back * 0.069, 0.0302))


## Épaisseur de la main à cette articulation, en mètres.
static func joint_radius(joint: int) -> float:
	if joint == VrHandPose.PALM:
		return 0.017
	if joint == VrHandPose.WRIST:
		return 0.022
	if joint < XRHandTracker.HAND_JOINT_INDEX_FINGER_METACARPAL:
		return [0.0155, 0.0125, 0.0108, 0.0092][joint - 2]
	var rank: int = (joint - XRHandTracker.HAND_JOINT_INDEX_FINGER_METACARPAL) % 5
	var slim: float = 0.86 if joint >= XRHandTracker.HAND_JOINT_PINKY_FINGER_METACARPAL else 1.0
	return [0.0165, 0.0122, 0.0100, 0.0088, 0.0076][rank] * slim


static func _list_bones() -> void:
	for start: int in [6, 11, 16, 21]:
		_add_bone(VrHandPose.WRIST, start)
		for i: int in 4:
			_add_bone(start + i, start + i + 1)
	# La paume : des os en travers referment l'espace entre les doigts.
	for pair: Vector2i in [Vector2i(6, 11), Vector2i(11, 16), Vector2i(16, 21), Vector2i(7, 12), Vector2i(12, 17), Vector2i(17, 22), Vector2i(2, 7)]:
		_add_bone(pair.x, pair.y)
	_add_bone(VrHandPose.WRIST, 2)
	for i: int in range(2, 5):
		_add_bone(i, i + 1)


static func _add_bone(from: int, to: int) -> void:
	_bones.append(Vector4(from, to, joint_radius(from), joint_radius(to)))


static func _between(from: Vector3, to: Vector3, radius: float) -> Transform3D:
	var along: Vector3 = to - from
	var length: float = maxf(along.length(), 0.0005)
	var up: Vector3 = along / length
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	return Transform3D(Basis(side * radius, up * length, side.cross(up) * radius), (from + to) * 0.5)


func _fill(target: MultiMesh, mesh: Mesh, count: int, label: String) -> void:
	target.transform_format = MultiMesh.TRANSFORM_3D
	target.use_colors = true
	target.mesh = mesh
	target.instance_count = count
	for i: int in count:
		var bright: bool = target == _knuckles and i in [5, 10, 15, 20, 25]
		target.set_instance_color(i, TIP if bright else GLOVE)
		target.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = target
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.roughness = 0.55
	skin.rim_enabled = true
	skin.rim = 0.35
	instance.material_override = skin
	add_child(instance)
