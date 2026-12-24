class_name FakeHeadset
extends RefCounted
## Un casque de théâtre pour les tests : pose la tête et les mains où l'on
## veut, en passant par les mêmes traqueurs que le vrai.

var head: XRPositionalTracker = XRPositionalTracker.new()
var hands: Array[XRHandTracker] = [XRHandTracker.new(), XRHandTracker.new()]
## Gestes : 0 ouvert, 1 fermé.
var pinch: Array[float] = [0.0, 0.0]
var fist: Array[float] = [0.0, 0.0]


func _init() -> void:
	head.name = &"head"
	head.type = XRServer.TRACKER_HEAD
	XRServer.add_tracker(head)
	for side: int in 2:
		hands[side].name = VrHand.HAND_TRACKERS[side]
		hands[side].type = XRServer.TRACKER_HAND
		hands[side].hand = XRPositionalTracker.TRACKER_HAND_LEFT if side == 0 else XRPositionalTracker.TRACKER_HAND_RIGHT
		hands[side].hand_tracking_source = XRHandTracker.HAND_TRACKING_SOURCE_UNOBSTRUCTED
		XRServer.add_tracker(hands[side])


func remove() -> void:
	XRServer.remove_tracker(head)
	for tracker: XRHandTracker in hands:
		XRServer.remove_tracker(tracker)


## Pose de la tête dans la pièce du joueur (repère du casque).
func look(at: Vector3, yaw: float, pitch: float = 0.0) -> void:
	head.set_pose(&"default", Transform3D(Basis.from_euler(Vector3(pitch, yaw, 0.0)), at), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)


## Met le bout des doigts pincés de la main `side` au point `at`. `ahead` : vers
## où pointent les doigts, `up` : côté du pouce.
func reach(side: int, at: Vector3, ahead: Vector3 = Vector3.FORWARD, up: Vector3 = Vector3.UP) -> void:
	_pose(side, at, ahead, up, false)


## Met le bout de l'index au point `at`.
func touch(side: int, at: Vector3, ahead: Vector3 = Vector3.FORWARD, up: Vector3 = Vector3.UP) -> void:
	_pose(side, at, ahead, up, true)


func lose(side: int) -> void:
	hands[side].has_tracking_data = false


func _pose(side: int, at: Vector3, ahead: Vector3, up: Vector3, by_index: bool) -> void:
	var z: Vector3 = -(up - ahead * up.dot(ahead)).normalized()
	var y: Vector3 = -ahead.normalized()
	var grip: Transform3D = Transform3D(Basis(y.cross(z), y, z), Vector3.ZERO)
	var shape: VrHandPose = VrHandPose.new(side)
	shape.from_grip(grip, pinch[side], fist[side])
	var shift: Vector3 = at - (shape.joints[VrHandPose.INDEX_TIP] if by_index else shape.pinch_point())
	var tracker: XRHandTracker = hands[side]
	for joint: int in VrHandPose.COUNT:
		tracker.set_hand_joint_transform(joint as XRHandTracker.HandJoint, Transform3D(Basis.IDENTITY, shape.joints[joint] + shift))
		tracker.set_hand_joint_flags(joint as XRHandTracker.HandJoint, 15 as XRHandTracker.HandJointFlags)
	tracker.has_tracking_data = true
