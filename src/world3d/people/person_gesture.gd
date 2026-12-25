class_name PersonGesture
extends SkeletonModifier3D
## Un geste de la main gauche posé par-dessus l'animation d'un personnage :
## doigt d'honneur, pouce levé, V, cornes, coucou. La droite tient parfois un
## gadget. Les directions sont dans le repère du squelette : +z devant lui, +x
## à sa gauche. Le bras se lève et retombe avec `influence`.

const UP: Vector3 = Vector3(0, 1, 0)
const AHEAD: Vector3 = Vector3(0, 0, 1)
## Au repos (bras en croix) : vers où vont les doigts, et la paume.
const REST_FINGERS: Vector3 = Vector3(1, 0, 0)
const REST_PALM: Vector3 = Vector3(0, -1, 0)
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
const FOLDS: Array[float] = [1.45, 1.75, 1.1]
const THUMB_FOLDS: Array[float] = [0.35, 0.75, 0.9]
## Le pouce dressé, main au repos.
const THUMB_OUT: Vector3 = Vector3(0.2, 0.05, 0.98)
const RAISE_SPEED: float = 5.5
const WAVE_SPEED: float = 9.5
const WAVE_ANGLE: float = 0.38
## Part de la torsion du poignet que prend l'avant-bras.
const TWIST_SHARE: float = 0.65

## bras, avant-bras, doigts et paume : directions ; `folded` : doigts repliés
## (index, majeur, annulaire, auriculaire) ; `thumb` : pouce dressé.
const POSES: Dictionary[StringName, Dictionary] = {
	&"finger": {"arm": Vector3(0.38, -0.62, 0.68), "forearm": Vector3(-0.1, 0.9, 0.42), "fingers": Vector3(0, 1, 0.12),
			"palm": Vector3(0, 0.12, -1), "folded": [true, false, true, true], "thumb": false},
	&"thumbs_up": {"arm": Vector3(0.3, -0.72, 0.62), "forearm": Vector3(-0.12, 0.45, 0.88), "fingers": Vector3(-0.45, 0, 0.9),
			"palm": Vector3(-0.9, 0, -0.45), "folded": [true, true, true, true], "thumb": true},
	&"victory": {"arm": Vector3(0.5, -0.6, 0.6), "forearm": Vector3(0.05, 0.92, 0.38), "fingers": Vector3(0, 1, 0.05),
			"palm": Vector3(0, -0.05, 1), "folded": [false, false, true, true], "thumb": false},
	&"horns": {"arm": Vector3(0.7, -0.25, 0.6), "forearm": Vector3(0.05, 0.95, 0.3), "fingers": Vector3(0, 1, 0.05),
			"palm": Vector3(0, -0.05, 1), "folded": [false, true, true, false], "thumb": false},
	&"wave": {"arm": Vector3(0.75, -0.2, 0.55), "forearm": Vector3(0.1, 0.96, 0.22), "fingers": Vector3(0, 1, 0.05),
			"palm": Vector3(0, -0.05, 1), "folded": [false, false, false, false], "thumb": true},
}

var gesture: StringName = &""
var _wanted: float = 0.0
var _clock: float = 0.0
var _bones: Dictionary[String, int] = {}


## Prêt à servir sous le squelette de `body`, ou null s'il n'en a pas.
static func attach(body: Node) -> PersonGesture:
	var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or (skeletons[0] as Skeleton3D).find_bone("hand_l") < 0:
		return null
	var result: PersonGesture = PersonGesture.new()
	result.name = "Gesture"
	result.active = false
	result.influence = 0.0
	skeletons[0].add_child(result)
	return result


func raise(pose: StringName) -> void:
	gesture = pose
	_wanted = 1.0
	_clock = 0.0
	active = true


func lower() -> void:
	_wanted = 0.0


func advance(delta: float) -> void:
	if not active:
		return
	_clock += delta
	influence = move_toward(influence, _wanted, RAISE_SPEED * delta)
	if influence <= 0.0 and _wanted <= 0.0:
		active = false


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or not POSES.has(gesture):
		return
	var pose: Dictionary = POSES[gesture]
	var sway: Quaternion = Quaternion(AHEAD, sin(_clock * WAVE_SPEED) * WAVE_ANGLE if gesture == &"wave" else 0.0)
	var arm: Vector3 = (pose["arm"] as Vector3).normalized()
	var forearm: Vector3 = sway * (pose["forearm"] as Vector3).normalized()
	var fingers: Vector3 = sway * (pose["fingers"] as Vector3).normalized()
	var palm: Vector3 = sway * (pose["palm"] as Vector3).normalized()
	_turn(skeleton, "upperarm_l", Quaternion(REST_FINGERS, arm))
	var straight: Quaternion = Quaternion(REST_FINGERS, forearm)
	_turn(skeleton, "lowerarm_l", straight.slerp(_aim(forearm, palm), TWIST_SHARE))
	_turn(skeleton, "hand_l", _aim(fingers, palm))
	var folded: Array = pose["folded"]
	for finger: int in FINGERS.size():
		for joint: int in 3:
			_fold(skeleton, "%s_0%d_l" % [FINGERS[finger], joint + 1], FOLDS[joint] if bool(folded[finger]) else 0.06)
	for joint: int in 3:
		_fold(skeleton, "thumb_0%d_l" % (joint + 1), 0.0 if bool(pose["thumb"]) else THUMB_FOLDS[joint])
	if bool(pose["thumb"]):
		_turn(skeleton, "thumb_01_l", _aim(fingers, palm) * _arc_from(skeleton, "thumb_01_l", THUMB_OUT.normalized()))


## Oriente un os : `turn` part de sa position bras en croix.
func _turn(skeleton: Skeleton3D, bone: String, turn: Quaternion) -> void:
	var index: int = _bone(skeleton, bone)
	var origin: Vector3 = skeleton.get_bone_global_pose(index).origin
	skeleton.set_bone_global_pose(index, Transform3D(Basis(turn) * skeleton.get_bone_global_rest(index).basis, origin))


## Plie une phalange vers la paume.
func _fold(skeleton: Skeleton3D, bone: String, angle: float) -> void:
	var index: int = _bone(skeleton, bone)
	var rest: Quaternion = skeleton.get_bone_rest(index).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(index, rest * Quaternion(Vector3.RIGHT, angle))


func _arc_from(skeleton: Skeleton3D, bone: String, way: Vector3) -> Quaternion:
	return Quaternion(skeleton.get_bone_global_rest(_bone(skeleton, bone)).basis.y.normalized(), way)


## Rotation qui amène les doigts vers `ahead` et la paume vers `palm`.
static func _aim(ahead: Vector3, palm: Vector3) -> Quaternion:
	return (_frame(ahead, palm) * _frame(REST_FINGERS, REST_PALM).inverse()).get_rotation_quaternion()


static func _frame(ahead: Vector3, palm: Vector3) -> Basis:
	var x: Vector3 = ahead.normalized()
	var z: Vector3 = x.cross(palm).normalized()
	return Basis(x, z.cross(x), z)


func _bone(skeleton: Skeleton3D, bone: String) -> int:
	if not _bones.has(bone):
		_bones[bone] = skeleton.find_bone(bone)
	return _bones[bone]
