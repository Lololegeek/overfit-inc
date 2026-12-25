class_name RimGrip
extends RefCounted
## Pose d'une main refermée sur la jante du volant : la paume dehors, les
## doigts qui passent derrière, le pouce posé le long. Sert au casque (la main
## dessinée colle au volant) comme aux mains du conducteur sur écran.

## Du centre de la jante au milieu des doigts : la jante plus la peau.
const WRAP: float = CarCabin.RIM + 0.0105
## Place de chaque doigt le long de la jante, de l'index à l'auriculaire (m).
const ALONG: Array[float] = [0.031, 0.009, -0.013, -0.034]
## Position autour de la jante : 0 face au conducteur, 90° à l'extérieur,
## 180° derrière. Base du doigt puis angle couvert par chaque phalange.
const KNUCKLE_AT: float = 74.0
const BONES: Array[Array] = [[88.0, 56.0, 46.0], [94.0, 60.0, 48.0], [90.0, 58.0, 46.0], [78.0, 48.0, 42.0]]
const HAND_LENGTH: float = 0.1


## `wheel` : repère du volant (dans celui de la main dessinée), `angle` : place
## de la main sur la jante (0 en haut, positif vers la gauche), `elbow` : coude.
static func apply(pose: VrHandPose, wheel: Transform3D, angle: float, elbow: Vector3) -> void:
	# Le pouce pointe vers le haut de la jante, des deux côtés.
	var way: float = -1.0 if pose.side == 0 else 1.0
	for finger: int in 4:
		var base: int = XRHandTracker.HAND_JOINT_INDEX_FINGER_METACARPAL + finger * 5
		var at: float = angle + way * ALONG[finger] / CarCabin.WHEEL_RADIUS
		var around: float = KNUCKLE_AT
		pose.joints[base + 1] = _spot(wheel, at, around, WRAP + 0.004)
		for bone: int in 3:
			around += float(BONES[finger][bone])
			pose.joints[base + 2 + bone] = _spot(wheel, at, around, WRAP)
	var heart: Vector3 = (pose.joints[VrHandPose.MIDDLE_KNUCKLE] + pose.joints[VrHandPose.INDEX_KNUCKLE]
			+ pose.joints[VrHandPose.PINKY_KNUCKLE]) / 3.0
	var out: Vector3 = (wheel.basis * Vector3(sin(angle), 0.0, cos(angle))).normalized()
	var back: Vector3 = wheel.basis.y.normalized() * 0.45 + out * 0.3
	pose.joints[VrHandPose.WRIST] = heart + (back + (elbow - heart).normalized()).normalized() * HAND_LENGTH
	var wrist: Vector3 = pose.joints[VrHandPose.WRIST]
	pose.joints[VrHandPose.PALM] = wrist.lerp(heart, 0.6)
	for finger: int in 4:
		var base: int = XRHandTracker.HAND_JOINT_INDEX_FINGER_METACARPAL + finger * 5
		pose.joints[base] = wrist.lerp(pose.joints[base + 1], 0.35)
	var root: Vector3 = wrist.lerp(pose.joints[VrHandPose.INDEX_KNUCKLE], 0.32)
	var thumb: int = XRHandTracker.HAND_JOINT_THUMB_METACARPAL
	pose.joints[thumb] = root.lerp(_spot(wheel, angle + way * 0.17, -10.0, WRAP + 0.012), 0.2)
	pose.joints[thumb + 1] = _spot(wheel, angle + way * 0.17, 4.0, WRAP + 0.012)
	pose.joints[thumb + 2] = _spot(wheel, angle + way * 0.34, -14.0, WRAP + 0.004)
	pose.joints[thumb + 3] = _spot(wheel, angle + way * 0.47, -24.0, WRAP)
	pose.valid = true


## Point à `around` degrés autour de la jante, à la place `angle` du volant.
static func _spot(wheel: Transform3D, angle: float, around: float, reach: float) -> Vector3:
	var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
	var turn: float = deg_to_rad(around)
	return wheel * (out * (CarCabin.WHEEL_RADIUS + sin(turn) * reach) + Vector3.UP * cos(turn) * reach)
