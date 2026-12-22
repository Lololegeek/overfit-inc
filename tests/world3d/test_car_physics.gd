extends GutTest

const FRAME: float = 1.0 / 60.0


func _launched(frames: int) -> CarPhysics:
	var physics: CarPhysics = CarPhysics.new()
	for frame: int in frames:
		physics.step(1.0, 0.0, FRAME)
	return physics


func test_full_lock_at_speed_does_not_spin_out() -> void:
	var physics: CarPhysics = _launched(600)
	for frame: int in 240:
		physics.step(1.0, 1.0, FRAME)
	assert_lt(physics.yaw_rate, 0.0, "Volant à droite : la voiture tourne à droite.")
	assert_lt(absf(physics.lateral), 2.5, "Elle élargit sa trajectoire, sans partir en travers.")
	for frame: int in 120:
		physics.step(1.0, 0.0, FRAME)
	assert_almost_eq(physics.yaw_rate, 0.0, 0.02, "Volant lâché, elle reprend la ligne droite.")


func test_slow_turn_pivots_on_the_rear_axle() -> void:
	var physics: CarPhysics = CarPhysics.new()
	for frame: int in 60:
		physics.step(0.3, -1.0, FRAME)
	assert_gt(physics.yaw_rate, 0.0, "Volant à gauche : elle tourne à gauche.")
	var radius: float = physics.speed / physics.yaw_rate
	assert_gt(radius, 3.0, "Un vrai rayon de braquage, pas une toupie.")
	assert_lt(radius, 6.0, "Mais assez court pour un demi-tour dans la rue.")


func test_steering_wheel_turns_progressively() -> void:
	var physics: CarPhysics = CarPhysics.new()
	physics.step(0.0, 1.0, FRAME)
	assert_lt(absf(physics.steer_angle), CarPhysics.STEER_MAX * 0.2, "Le volant ne saute pas en butée d'un coup.")
	var fast: CarPhysics = _launched(600)
	assert_lt(fast.max_steer(), CarPhysics.STEER_MAX * 0.3, "À pleine vitesse, on braque peu.")


func test_coasting_slows_down_gently() -> void:
	var physics: CarPhysics = _launched(300)
	var cruising: float = physics.speed
	for frame: int in 60:
		physics.step(0.0, 0.0, FRAME)
	assert_lt(physics.speed, cruising)
	assert_gt(physics.speed, cruising - 3.5, "Lâcher l'accélérateur n'est pas un coup de frein.")


func test_wall_keeps_the_sliding_part() -> void:
	var physics: CarPhysics = _launched(300)
	var lost: float = physics.collide(Vector3(0.0, 0.0, physics.speed * 0.6))
	assert_gt(lost, 0.0)
	assert_gt(physics.speed, 0.0, "La voiture glisse le long du mur, elle ne rebondit pas en arrière.")


func test_braking_pitches_the_nose_down() -> void:
	var physics: CarPhysics = _launched(300)
	for frame: int in 20:
		physics.step(-1.0, 0.0, FRAME)
	assert_lt(physics.felt.y, -3.0, "On sent le freinage vers l'avant.")
