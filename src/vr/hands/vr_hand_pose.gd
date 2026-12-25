class_name VrHandPose
extends RefCounted
## Les 26 articulations d'une main, dans le repère du casque, d'où qu'elles
## viennent : le suivi des mains, ou une main reconstituée autour de la manette
## quand le casque ne fournit que sa position. Donnée pure : les gestes et le
## dessin de la main ne savent pas d'où elle sort.

const COUNT: int = XRHandTracker.HAND_JOINT_MAX
const PALM: int = XRHandTracker.HAND_JOINT_PALM
const WRIST: int = XRHandTracker.HAND_JOINT_WRIST
const THUMB_TIP: int = XRHandTracker.HAND_JOINT_THUMB_TIP
const INDEX_KNUCKLE: int = XRHandTracker.HAND_JOINT_INDEX_FINGER_PHALANX_PROXIMAL
const INDEX_TIP: int = XRHandTracker.HAND_JOINT_INDEX_FINGER_TIP
const MIDDLE_KNUCKLE: int = XRHandTracker.HAND_JOINT_MIDDLE_FINGER_PHALANX_PROXIMAL
const MIDDLE_TIP: int = XRHandTracker.HAND_JOINT_MIDDLE_FINGER_TIP
const RING_TIP: int = XRHandTracker.HAND_JOINT_RING_FINGER_TIP
const PINKY_KNUCKLE: int = XRHandTracker.HAND_JOINT_PINKY_FINGER_PHALANX_PROXIMAL
const PINKY_TIP: int = XRHandTracker.HAND_JOINT_PINKY_FINGER_TIP

## Doigts longs d'une main de taille moyenne : départ au milieu de la paume
## (vers les doigts, vers le pouce) et longueur des trois phalanges, en mètres.
const FINGERS: Array[Array] = [
	[Vector2(0.038, 0.026), [0.043, 0.026, 0.022]],
	[Vector2(0.042, 0.004), [0.048, 0.030, 0.024]],
	[Vector2(0.037, -0.017), [0.044, 0.028, 0.023]],
	[Vector2(0.028, -0.036), [0.034, 0.020, 0.020]],
]
const CURL: Array[float] = [1.25, 1.65, 1.0]
const REST_CURL: float = 0.16
## Longueur du pouce, ses trois os mis bout à bout.
const THUMB_LENGTH: float = 0.1055

## 0 : main gauche, 1 : main droite.
var side: int = 0
var joints: PackedVector3Array = PackedVector3Array()
var valid: bool = false


func _init(hand: int = 0) -> void:
	side = hand
	joints.resize(COUNT)


## Lit le suivi des mains. Faux s'il ne voit rien.
func read_tracker(tracker: XRHandTracker, frame: Transform3D = Transform3D.IDENTITY) -> bool:
	if tracker == null or not tracker.has_tracking_data:
		return false
	if not tracker.get_hand_joint_flags(INDEX_TIP as XRHandTracker.HandJoint) & XRHandTracker.HAND_JOINT_FLAG_POSITION_VALID:
		return false
	for i: int in COUNT:
		joints[i] = frame * tracker.get_hand_joint_transform(i as XRHandTracker.HandJoint).origin
	valid = true
	return true


## Main reconstituée autour d'une manette : `grip` est sa prise en main
## (convention OpenXR), `trigger` et `squeeze` referment les doigts.
func from_grip(grip: Transform3D, trigger: float, squeeze: float) -> void:
	var ahead: Vector3 = -grip.basis.y.normalized()
	var up: Vector3 = -grip.basis.z.normalized()
	var facing: Vector3 = grip.basis.x.normalized() * (1.0 if side == 0 else -1.0)
	joints[PALM] = grip.origin
	joints[WRIST] = grip.origin - ahead * 0.075
	for finger: int in 4:
		var spread: Vector2 = FINGERS[finger][0]
		var lengths: Array = FINGERS[finger][1]
		var bend: float = maxf(REST_CURL, (trigger * 0.55 if finger == 0 else squeeze * 0.92))
		var base: int = XRHandTracker.HAND_JOINT_INDEX_FINGER_METACARPAL + finger * 5
		var knuckle: Vector3 = grip.origin + ahead * spread.x + up * spread.y - facing * 0.006
		joints[base] = grip.origin - ahead * 0.045 + up * spread.y * 0.6
		joints[base + 1] = knuckle
		var angle: float = 0.0
		var at: Vector3 = knuckle
		for bone: int in 3:
			angle += CURL[bone] * bend
			at += (ahead * cos(angle) + facing * sin(angle)) * float(lengths[bone])
			joints[base + 2 + bone] = at
	# Le pouce vient au contact de l'index quand on appuie sur la gâchette.
	var root: Vector3 = grip.origin - ahead * 0.035 + up * 0.024 + facing * 0.012
	var open_tip: Vector3 = root + ahead * 0.066 + up * 0.061 + facing * 0.033
	var tip: Vector3 = open_tip.lerp(joints[INDEX_TIP] + facing * 0.004 - ahead * 0.008, clampf(trigger, 0.0, 1.0))
	# Plus le bout se rapproche, plus les articulations sortent, côté ongle.
	var slack: float = sqrt(maxf(0.0, THUMB_LENGTH * THUMB_LENGTH - root.distance_squared_to(tip)))
	var bulge: Vector3 = (up - facing * 0.25).normalized() * slack * 0.27
	joints[XRHandTracker.HAND_JOINT_THUMB_METACARPAL] = root
	joints[XRHandTracker.HAND_JOINT_THUMB_PHALANX_PROXIMAL] = root.lerp(tip, 0.33) + bulge * 0.8
	joints[XRHandTracker.HAND_JOINT_THUMB_PHALANX_DISTAL] = root.lerp(tip, 0.7) + bulge
	joints[THUMB_TIP] = tip
	valid = true


## Point entre le pouce et l'index, là où l'on tient les petites choses.
func pinch_point() -> Vector3:
	return (joints[THUMB_TIP] + joints[INDEX_TIP]) * 0.5


func pinch_gap() -> float:
	return joints[THUMB_TIP].distance_to(joints[INDEX_TIP])


## Distance moyenne du bout des trois derniers doigts au milieu de la paume.
func fist_gap() -> float:
	var palm: Vector3 = joints[PALM]
	return (joints[MIDDLE_TIP].distance_to(palm) + joints[RING_TIP].distance_to(palm)
			+ joints[PINKY_TIP].distance_to(palm)) / 3.0


## Du poignet vers les doigts.
func forward() -> Vector3:
	return (joints[MIDDLE_KNUCKLE] - joints[WRIST]).normalized()


## Direction que regarde la paume.
func palm_normal() -> Vector3:
	var across: Vector3 = joints[INDEX_KNUCKLE] - joints[PINKY_KNUCKLE]
	var normal: Vector3 = forward().cross(across).normalized()
	return normal if side == 0 else -normal


## Repère de la main : -z vers les doigts, +y vers le dos de la main.
func frame() -> Transform3D:
	var back: Vector3 = -palm_normal()
	var ahead: Vector3 = forward()
	if back.length_squared() < 0.5 or ahead.length_squared() < 0.5:
		return Transform3D(Basis.IDENTITY, joints[PALM])
	return Transform3D(Basis.looking_at(ahead, back), joints[PALM])
