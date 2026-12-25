class_name VrHandSign
extends RefCounted
## Les signes d'une main nue : doigt d'honneur, pouce levé, V, cornes. On
## compare, doigt par doigt, la distance de la base au bout à la longueur des
## phalanges : un doigt tendu est droit, un doigt replié est court. Un signe
## compte quand il a tenu HOLD secondes, et une seule fois par signe.

const HOLD: float = 0.22
## Un signe perdu moins longtemps que ça n'est pas refait, juste mal suivi.
const LAPSE: float = 0.35
const STRAIGHT: float = 0.88
const BENT: float = 0.76
## Vers le haut : les doigts dressés, le pouce levé (cosinus).
const RAISED: float = 0.35
const THUMB_RAISED: float = 0.72
## Écart du pouce à la base de l'index, pour ne pas le confondre avec un poing.
const THUMB_AWAY: float = 0.042
const NONE: StringName = &""
const FINGER: StringName = &"finger"
const THUMBS_UP: StringName = &"thumbs_up"
const VICTORY: StringName = &"victory"
const HORNS: StringName = &"horns"

var _sign: StringName = NONE
var _held: float = 0.0
var _lost: float = 0.0
var _told: bool = false


## À appeler à chaque image avec le signe lu ; rend le signe au moment où il
## est sûr, sinon NONE.
func update(now: StringName, delta: float) -> StringName:
	if now != _sign:
		_lost += delta
		if now == NONE and _lost < LAPSE:
			return NONE
		_sign = now
		_held = 0.0
		_told = false
	_lost = 0.0
	_held += delta
	if _sign == NONE or _told or _held < HOLD:
		return NONE
	_told = true
	return _sign


## Le signe que fait la main en ce moment (repère du casque, y vers le haut).
static func read(pose: VrHandPose) -> StringName:
	if not pose.valid:
		return NONE
	var up: Array[bool] = []
	var bent: int = 0
	for finger: int in 4:
		var length: float = straightness(pose, finger)
		if length < STRAIGHT and length > BENT:
			return NONE
		up.append(length >= STRAIGHT)
		bent += 0 if up[finger] else 1
	if bent == 4:
		return THUMBS_UP if _thumb_is_up(pose) else NONE
	if up == [false, true, false, false]:
		return FINGER if _raised(pose, 1) else NONE
	if up == [true, true, false, false]:
		return VICTORY if _raised(pose, 1) else NONE
	if up == [true, false, false, true]:
		return HORNS if _raised(pose, 0) else NONE
	return NONE


## La main grande ouverte, doigts vers le haut : prête à faire coucou.
static func is_open(pose: VrHandPose) -> bool:
	if not pose.valid or not _raised(pose, 1):
		return false
	for finger: int in 4:
		if straightness(pose, finger) < STRAIGHT:
			return false
	return true


## 1 : doigt tout droit ; vers 0,5 : replié dans la paume. 0 index, 3 auriculaire.
static func straightness(pose: VrHandPose, finger: int) -> float:
	var base: int = _knuckle(finger)
	var length: float = 0.0
	for bone: int in 3:
		length += pose.joints[base + bone].distance_to(pose.joints[base + bone + 1])
	return pose.joints[base].distance_to(pose.joints[base + 3]) / length if length > 0.01 else 0.8


static func _knuckle(finger: int) -> int:
	return VrHandPose.INDEX_KNUCKLE + finger * 5


static func _raised(pose: VrHandPose, finger: int) -> bool:
	var base: int = _knuckle(finger)
	return (pose.joints[base + 3] - pose.joints[base]).normalized().y > RAISED


static func _thumb_is_up(pose: VrHandPose) -> bool:
	var tip: Vector3 = pose.joints[VrHandPose.THUMB_TIP]
	var root: Vector3 = pose.joints[XRHandTracker.HAND_JOINT_THUMB_PHALANX_PROXIMAL]
	return (tip - root).normalized().y > THUMB_RAISED and tip.distance_to(pose.joints[VrHandPose.INDEX_KNUCKLE]) > THUMB_AWAY
