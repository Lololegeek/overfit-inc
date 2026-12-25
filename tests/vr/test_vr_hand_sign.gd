extends GutTest
## Les signes des mains nues : chacun est reconnu, une main normale n'en fait
## pas, et un signe ne part qu'une fois.

const FINGER: Array[bool] = [false, true, false, false]
const VICTORY: Array[bool] = [true, true, false, false]
const HORNS: Array[bool] = [true, false, false, true]
const FIST: Array[bool] = [false, false, false, false]
const OPEN: Array[bool] = [true, true, true, true]


func _read(side: int, straight: Array[bool], ahead: Vector3 = Vector3.UP, up: Vector3 = Vector3.RIGHT) -> StringName:
	return VrHandSign.read(FakeHeadset.shaped(side, straight, ahead, up))


func test_each_sign_is_read_with_both_hands() -> void:
	for side: int in 2:
		assert_eq(_read(side, FINGER), VrHandSign.FINGER)
		assert_eq(_read(side, VICTORY), VrHandSign.VICTORY)
		assert_eq(_read(side, HORNS), VrHandSign.HORNS)
		assert_eq(_read(side, FIST, Vector3.FORWARD, Vector3.UP), VrHandSign.THUMBS_UP)


func test_ordinary_hands_say_nothing() -> void:
	assert_eq(_read(1, OPEN), VrHandSign.NONE)
	assert_eq(_read(1, FIST, Vector3.FORWARD, Vector3.RIGHT), VrHandSign.NONE, "un poing, pouce de côté")
	assert_eq(_read(1, FINGER, Vector3.DOWN), VrHandSign.NONE, "vers le sol, ça ne vise personne")
	assert_eq(_read(1, [true, false, false, false] as Array[bool], Vector3.FORWARD, Vector3.UP), VrHandSign.NONE, "montrer du doigt")
	var pose: VrHandPose = VrHandPose.new(1)
	for pinch: float in [0.0, 0.5, 1.0]:
		pose.from_grip(Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3.ZERO), pinch, 0.0)
		assert_eq(VrHandSign.read(pose), VrHandSign.NONE, "pincer n'est pas un signe")


func test_a_sign_is_told_once_until_it_is_dropped() -> void:
	var reader: VrHandSign = VrHandSign.new()
	var told: int = 0
	for frame: int in 60:
		# Le suivi perd le signe quelques images, au milieu.
		var now: StringName = VrHandSign.NONE if frame in range(30, 36) else VrHandSign.FINGER
		told += 1 if reader.update(now, 1.0 / 60.0) == VrHandSign.FINGER else 0
	assert_eq(told, 1)
	for frame: int in 40:
		reader.update(VrHandSign.NONE, 1.0 / 60.0)
	for frame: int in 30:
		told += 1 if reader.update(VrHandSign.FINGER, 1.0 / 60.0) == VrHandSign.FINGER else 0
	assert_eq(told, 2, "refait, il compte de nouveau")


func test_waving_needs_to_go_back_and_forth() -> void:
	var wave: VrWave = VrWave.new()
	var waved: int = 0
	for frame: int in 72:
		waved += 1 if wave.update(true, float(frame) * 0.01, 1.0 / 72.0) else 0
	assert_eq(waved, 0, "la main qui passe n'est pas un coucou")
	for frame: int in 108:
		waved += 1 if wave.update(true, 0.72 + sin(float(frame) / 72.0 * TAU * 2.0) * 0.06, 1.0 / 72.0) else 0
	assert_gt(waved, 0)
	assert_false(wave.update(false, 0.0, 1.0))
