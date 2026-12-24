extends GutTest
## Les mains : articulations, orientation et gestes, à la manette comme au suivi.


func _grip() -> Transform3D:
	# Main droite devant soi, doigts vers l'avant (-z), pouce en haut.
	return Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0.2, 1.2, -0.3))


func test_controller_hand_points_ahead_with_thumb_up() -> void:
	for side: int in 2:
		var pose: VrHandPose = VrHandPose.new(side)
		pose.from_grip(_grip(), 0.0, 0.0)
		assert_true(pose.valid)
		assert_gt(pose.forward().dot(Vector3.FORWARD), 0.95, "les doigts vont vers l'avant")
		var inward: Vector3 = Vector3.RIGHT if side == 0 else Vector3.LEFT
		assert_gt(pose.palm_normal().dot(inward), 0.95, "la paume regarde l'autre main")
		assert_gt(pose.joints[VrHandPose.THUMB_TIP].y, pose.joints[VrHandPose.PINKY_TIP].y, "le pouce est en haut")


func test_trigger_pinches_and_grip_closes_the_fist() -> void:
	var pose: VrHandPose = VrHandPose.new(1)
	pose.from_grip(_grip(), 0.0, 0.0)
	assert_gt(pose.pinch_gap(), VrHand.PINCH_OPEN)
	assert_gt(pose.fist_gap(), VrHand.FIST_OPEN)
	pose.from_grip(_grip(), 1.0, 0.0)
	assert_lt(pose.pinch_gap(), VrHand.PINCH_CLOSE)
	pose.from_grip(_grip(), 0.0, 1.0)
	assert_lt(pose.fist_gap(), VrHand.FIST_CLOSE)


func test_finger_bones_keep_human_lengths() -> void:
	var pose: VrHandPose = VrHandPose.new(0)
	for closed: float in [0.0, 0.5, 1.0]:
		pose.from_grip(_grip(), closed, closed)
		var bone: float = pose.joints[VrHandPose.INDEX_KNUCKLE].distance_to(pose.joints[VrHandPose.INDEX_KNUCKLE + 1])
		assert_almost_eq(bone, 0.043, 0.001)


func test_frame_is_a_proper_rotation() -> void:
	var pose: VrHandPose = VrHandPose.new(0)
	pose.from_grip(_grip(), 0.3, 0.2)
	var frame: Transform3D = pose.frame()
	assert_almost_eq(frame.basis.determinant(), 1.0, 0.001)
	assert_gt((-frame.basis.z).dot(pose.forward()), 0.99)
	assert_gt(frame.basis.y.dot(-pose.palm_normal()), 0.95)


func test_unseen_hand_is_not_read() -> void:
	var tracker: XRHandTracker = XRHandTracker.new()
	assert_false(VrHandPose.new(0).read_tracker(tracker))
	assert_false(VrHandPose.new(0).read_tracker(null))


func test_gesture_needs_two_thresholds() -> void:
	var pinch: VrGesture = VrGesture.new(0.02, 0.04)
	pinch.update(0.03)
	assert_false(pinch.held)
	pinch.update(0.015)
	assert_true(pinch.held and pinch.started)
	pinch.update(0.03)
	assert_true(pinch.held, "un tremblement ne lâche pas la pièce")
	assert_false(pinch.started)
	pinch.update(0.05)
	assert_true(pinch.ended and not pinch.held)
