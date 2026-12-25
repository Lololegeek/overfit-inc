class_name VrHand
extends Node3D
## Une main du joueur : lit le suivi des mains ou la manette, en tire les
## gestes (pincer, attraper, viser, toucher du doigt) et se dessine. Tout ce
## qui l'entoure lit ses points en repère du monde.

const TRACKERS: Array[StringName] = [&"left_hand", &"right_hand"]
const HAND_TRACKERS: Array[StringName] = [&"/user/hand_tracker/left", &"/user/hand_tracker/right"]
const PINCH_CLOSE: float = 0.02
const PINCH_OPEN: float = 0.038
const FIST_CLOSE: float = 0.058
const FIST_OPEN: float = 0.078
## Épaule estimée sous la tête, d'où part le rayon de visée des mains nues.
const SHOULDER: Vector3 = Vector3(0.17, -0.2, 0.04)
const AIM_SMOOTH: float = 18.0
const VELOCITY_FRAMES: int = 5

var side: int = 0
var pose: VrHandPose
var pinch: VrGesture = VrGesture.new(PINCH_CLOSE, PINCH_OPEN)
var fist: VrGesture = VrGesture.new(FIST_CLOSE, FIST_OPEN)
## Pincer ou serrer : tenir quelque chose.
var grab: VrGesture = VrGesture.new(0.5, 0.5)
## Signe que fait la main nue en ce moment (VrHandSign), brut.
var sign_now: StringName = VrHandSign.NONE
## Ce que la main tient ou fait déjà ; les autres outils la laissent tranquille.
var busy: Object = null
## Pose dessinée à la place de la vraie (main refermée sur le volant), ou null.
var worn: VrHandPose = null
var controller: XRController3D = XRController3D.new()
var _skin: VrHandSkin = VrHandSkin.new()
var _bare: bool = false
var _aim_from: Vector3 = Vector3.ZERO
var _aim_to: Vector3 = Vector3.FORWARD
var _trail: PackedVector3Array = PackedVector3Array()
var _trail_time: PackedFloat32Array = PackedFloat32Array()


static func create(hand: int) -> VrHand:
	var result: VrHand = VrHand.new()
	result.side = hand
	result.name = "LeftHand" if hand == 0 else "RightHand"
	result.pose = VrHandPose.new(hand)
	result.controller.name = "Controller%d" % hand
	result.controller.tracker = TRACKERS[hand]
	result.controller.pose = &"grip"
	return result


func _ready() -> void:
	add_child(_skin)


## Une lecture par image. `head` : la tête, dans le même repère que la main.
func update(head: Transform3D, delta: float) -> void:
	var tracker: XRHandTracker = XRServer.get_tracker(HAND_TRACKERS[side]) as XRHandTracker
	var seen: bool = pose.read_tracker(tracker, XRServer.get_reference_frame())
	_bare = seen and tracker.hand_tracking_source != XRHandTracker.HAND_TRACKING_SOURCE_CONTROLLER
	var held: bool = controller.get_is_active() and controller.get_has_tracking_data() and not _bare
	if not seen and held:
		pose.from_grip(controller.transform, trigger(), squeeze())
	if not seen and not held:
		pose.valid = false
	visible = pose.valid
	if not pose.valid:
		_let_go()
		return
	if held:
		sign_now = VrHandSign.NONE
		pinch.set_held(trigger() > (0.35 if pinch.held else 0.6))
		fist.set_held(squeeze() > (0.35 if fist.held else 0.6))
	else:
		sign_now = VrHandSign.read(pose) if _bare else VrHandSign.NONE
		# En faisant un signe, le pouce frôle souvent l'index : ce n'est pas un pincement.
		if sign_now != VrHandSign.NONE and not pinch.held:
			pinch.set_held(false)
		else:
			pinch.update(pose.pinch_gap())
		fist.update(pose.fist_gap())
	grab.set_held(pinch.held or (fist.held and (held or grab.held)))
	_update_aim(head, held, delta)
	_remember(delta)
	_skin.draw(worn if worn != null else pose)


func is_bare() -> bool:
	return _bare


func is_free() -> bool:
	return pose.valid and busy == null


func trigger() -> float:
	return controller.get_float(&"trigger")


func squeeze() -> float:
	return controller.get_float(&"grip")


func stick() -> Vector2:
	return controller.get_vector2(&"primary") if not _bare else Vector2.ZERO


# --- Points de la main, en repère du monde -----------------------------------------

func point(joint: int) -> Vector3:
	return _space() * pose.joints[joint]


func finger() -> Vector3:
	return point(VrHandPose.INDEX_TIP)


func pinch_point() -> Vector3:
	return _space() * pose.pinch_point()


func frame() -> Transform3D:
	return _space() * pose.frame()


## Le poignet dessiné, là où se porte la montre.
func cuff() -> Transform3D:
	return _space() * _skin.cuff


## Ce qui bouge avec un objet tenu : l'orientation de la main, placée au bout
## des doigts.
func hold_frame() -> Transform3D:
	return Transform3D(frame().basis, pinch_point())


func aim_origin() -> Vector3:
	return _space() * _aim_from


func aim_direction() -> Vector3:
	return (_space().basis * _aim_to).normalized()


## Vitesse récente du bout des doigts, pour lancer (repère du monde).
func velocity() -> Vector3:
	var span: float = 0.0
	for i: int in range(1, _trail_time.size()):
		span += _trail_time[i]
	if span <= 0.0:
		return Vector3.ZERO
	return _space().basis * ((_trail[_trail.size() - 1] - _trail[0]) / span)


## Petite vibration de la manette ; sans effet à mains nues.
func pulse(strength: float = 0.4, seconds: float = 0.04) -> void:
	if not _bare and is_inside_tree():
		controller.trigger_haptic_pulse(&"haptic", 0.0, strength, seconds, 0.0)


func _space() -> Transform3D:
	return global_transform if is_inside_tree() else transform


func _update_aim(head: Transform3D, held: bool, delta: float) -> void:
	var from: Vector3
	var to: Vector3
	var aim: XRPose = _aim_pose() if held else null
	if aim != null:
		var ray: Transform3D = aim.get_adjusted_transform()
		from = ray.origin
		to = -ray.basis.z
	else:
		# Une main nue vise comme un bras : de l'épaule vers la base de l'index,
		# ce qui bouge bien moins que le doigt au moment de pincer.
		var level: Basis = Basis(Vector3.UP, head.basis.get_euler().y)
		var shoulder: Vector3 = head.origin + level * Vector3(SHOULDER.x * (-1.0 if side == 0 else 1.0), SHOULDER.y, SHOULDER.z)
		from = pose.joints[VrHandPose.INDEX_KNUCKLE]
		to = (from - shoulder).normalized()
	var ease_in: float = 1.0 - exp(-AIM_SMOOTH * delta) if _aim_to != Vector3.FORWARD else 1.0
	_aim_from = from
	_aim_to = _aim_to.slerp(to, ease_in).normalized() if _aim_to.dot(to) > -0.95 else to


func _aim_pose() -> XRPose:
	var tracker: XRPositionalTracker = XRServer.get_tracker(TRACKERS[side]) as XRPositionalTracker
	if tracker == null or not tracker.has_pose(&"aim"):
		return null
	var aim: XRPose = tracker.get_pose(&"aim")
	return aim if aim != null and aim.has_tracking_data else null


func _remember(delta: float) -> void:
	_trail.append(pose.pinch_point())
	_trail_time.append(delta)
	if _trail.size() > VELOCITY_FRAMES:
		_trail.remove_at(0)
		_trail_time.remove_at(0)


## Main perdue de vue : ce qu'elle tenait doit tomber.
func _let_go() -> void:
	sign_now = VrHandSign.NONE
	pinch.set_held(false)
	fist.set_held(false)
	grab.set_held(false)
	_trail.clear()
	_trail_time.clear()
