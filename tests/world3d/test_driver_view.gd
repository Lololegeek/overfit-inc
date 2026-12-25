extends GutTest
## Conduite à la première personne : habitacle, mains sur le volant, regard.

var _car: OverfitCar


func before_each() -> void:
	InputActions.register()
	var world: WorldData = WorldData.load_all()
	_car = OverfitCar.create(world.props, Color.PURPLE)
	add_child_autofree(_car)


func test_sitting_down_shows_the_road_from_the_seat() -> void:
	assert_null(_car.driver_view(), "rien n'est construit tant qu'on est à pied")
	_car.start_driving()
	var view: DriverView = _car.driver_view()
	assert_true(view.visible)
	assert_true(view.camera.current)
	assert_false(_car.body().visible, "l'habitacle remplace la carrosserie")
	view.advance(_car.physics, 0.016)
	assert_gt((-view.camera.global_basis.z).dot(_car.global_basis.z), 0.97, "on regarde devant")
	_car.stop_driving()
	assert_false(view.visible)
	assert_true(_car.body().visible)


func test_the_view_key_swaps_seat_and_chase_camera() -> void:
	watch_signals(_car)
	_car.start_driving()
	_car.toggle_view()
	assert_true(_car.camera.current)
	assert_true(_car.body().visible)
	assert_signal_emitted_with_parameters(_car, "view_changed", [false])
	_car.stop_driving()
	_car.start_driving()
	assert_true(_car.camera.current, "le choix du joueur est gardé")
	_car.toggle_view()
	assert_true(_car.driver_view().camera.current)


func test_both_hands_close_around_the_rim_and_follow_it() -> void:
	var body: DriverBody = DriverBody.create()
	add_child_autofree(body)
	for turn: float in [0.0, 0.7, -0.7]:
		body.hold(turn)
		for hand: int in 2:
			for joint: int in [VrHandPose.INDEX_TIP, VrHandPose.MIDDLE_TIP, VrHandPose.PINKY_TIP, VrHandPose.THUMB_TIP]:
				var local: Vector3 = CarCabin.wheel_frame().affine_inverse() * body.pose(hand).joints[joint]
				var off: float = Vector2(Vector2(local.x, local.z).length() - CarCabin.WHEEL_RADIUS, local.y).length()
				assert_between(off, CarCabin.RIM, CarCabin.RIM + 0.02, "le doigt touche la jante sans la traverser")
	body.hold(0.0)
	var straight: Vector3 = body.pose(0).pinch_point()
	assert_gt(straight.x, CarCabin.WHEEL_AT.x, "main gauche à gauche du volant")
	body.hold(0.7)
	assert_lt(body.pose(0).pinch_point().y, straight.y, "à gauche toute, la main gauche descend")
	assert_gt(body.pose(1).pinch_point().y, straight.y, "et la droite monte")


func test_the_head_turns_with_the_mouse_then_comes_back_to_the_road() -> void:
	_car.start_driving()
	var view: DriverView = _car.driver_view()
	_car.look(Vector2(300, 0))
	assert_lt(view.gaze().x, -0.4, "vers la droite")
	_car.look(Vector2(99999, 0))
	assert_almost_eq(view.gaze().x, -DriverView.MAX_YAW, 0.001)
	_car.physics.speed = 0.0
	for i: int in 200:
		view.advance(_car.physics, 0.02)
	assert_almost_eq(view.gaze().x, -DriverView.MAX_YAW, 0.001, "à l'arrêt, on regarde où on veut")
	_car.physics.speed = 10.0
	for i: int in 200:
		view.advance(_car.physics, 0.02)
	assert_almost_eq(view.gaze().x, 0.0, 0.02, "en roulant, on revient sur la route")
	_car.controls_enabled = false
	_car.look(Vector2(300, 0))
	assert_almost_eq(view.gaze().x, 0.0, 0.02, "rien ne bouge derrière un menu")


func test_wheel_and_needles_follow_the_car() -> void:
	_car.start_driving()
	var view: DriverView = _car.driver_view()
	var rest: Basis = view.cabin.wheel.basis
	_car.physics.steer_angle = 0.4
	_car.physics.speed = 10.0
	for i: int in 100:
		view.advance(_car.physics, 0.02)
	assert_gt(rest.get_rotation_quaternion().angle_to(view.cabin.wheel.basis.get_rotation_quaternion()), 1.0)
	assert_gt(CarCabin.needle_angle(0.0), CarCabin.needle_angle(1.0), "les aiguilles tournent dans le sens horaire")


func test_mirror_only_draws_while_driving() -> void:
	_car.start_driving()
	var mirror: CarMirror = _car.driver_view().get_node_or_null("Mirror") as CarMirror
	assert_not_null(mirror, "sur ordinateur")
	assert_true(mirror.enabled)
	_car.toggle_view()
	assert_false(mirror.enabled)


func test_the_hand_follows_every_joint() -> void:
	var skin: VrHandSkin = VrHandSkin.new()
	var pose: VrHandPose = VrHandPose.new(1)
	RimGrip.apply(pose, CarCabin.wheel_frame(), -1.3, Vector3(0.05, 0.66, -0.2))
	skin.draw(pose)
	add_child_autofree(skin)
	var bones: Skeleton3D = skin.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	assert_eq(bones.get_bone_count(), VrHandPose.COUNT, "un os par articulation")
	for joint: int in [VrHandPose.WRIST, VrHandPose.INDEX_KNUCKLE, VrHandPose.PINKY_KNUCKLE]:
		var bone: int = bones.find_bone(VrHandSkin.BONE_NAME % joint)
		assert_almost_eq(bones.get_bone_global_pose(bone).origin, pose.joints[joint], Vector3.ONE * 0.0005)
		assert_gt(bones.get_bone_global_pose(bone).basis.determinant(), 0.1, "la peau n'est ni retournée ni écrasée")


func test_the_thumb_never_twists() -> void:
	var skin: VrHandSkin = VrHandSkin.new()
	add_child_autofree(skin)
	var pose: VrHandPose = VrHandPose.new(0)
	pose.from_grip(Transform3D(Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT), Vector3.ZERO), 0.0, 0.0)
	skin.draw(pose)
	var bones: Skeleton3D = skin.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var last: Basis = Basis.IDENTITY
	for joint: int in range(VrHandPose.THUMB_TIP - 3, VrHandPose.THUMB_TIP):
		var bone: int = bones.find_bone(VrHandSkin.BONE_NAME % joint)
		var turn: Basis = (bones.get_bone_global_pose(bone).basis * bones.get_bone_global_rest(bone).basis.inverse()).orthonormalized()
		if joint > VrHandPose.THUMB_TIP - 3:
			assert_lt(rad_to_deg((last.inverse() * turn).get_rotation_quaternion().get_angle()), 40.0, "phalange %d" % joint)
		last = turn


func test_fingers_wrap_the_rim_without_entering_it() -> void:
	var pose: VrHandPose = VrHandPose.new(0)
	RimGrip.apply(pose, Transform3D.IDENTITY, 1.3, Vector3(0.4, -0.3, -0.3))
	for joint: int in range(VrHandPose.INDEX_KNUCKLE, VrHandPose.INDEX_TIP):
		for share: float in [0.0, 0.25, 0.5, 0.75]:
			var at: Vector3 = pose.joints[joint].lerp(pose.joints[joint + 1], share)
			var off: float = Vector2(Vector2(at.x, at.z).length() - CarCabin.WHEEL_RADIUS, at.y).length()
			assert_between(off, CarCabin.RIM + 0.005, CarCabin.RIM + 0.03, "articulation %d" % joint)


func test_the_driver_watch_shows_the_game_time() -> void:
	var body: DriverBody = DriverBody.create()
	add_child_autofree(body)
	body.show_time(15.5)
	var watch: WristWatch = body.get_node("WristWatch") as WristWatch
	assert_almost_eq(watch.position, body.pose(0).joints[VrHandPose.WRIST], Vector3.ONE * 0.001, "au poignet gauche")
	assert_almost_eq(wrapf(rad_to_deg(watch._hour_hand.rotation.z), -360.0, 0.0), -105.0, 0.1, "trois heures et demie")
	assert_almost_eq(rad_to_deg(watch._minute_hand.rotation.z), -180.0, 0.1)
