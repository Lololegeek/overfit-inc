extends GutTest


func test_one_day_lasts_ten_real_minutes_at_x1() -> void:
	var scale: TimeScale = TimeScale.new()
	assert_eq(scale.consume(600.0), GameClock.TICKS_PER_DAY)


func test_x3_is_three_times_faster() -> void:
	var scale: TimeScale = TimeScale.new()
	scale.set_speed(TimeScale.Speed.X3)
	assert_eq(scale.consume(200.0), GameClock.TICKS_PER_DAY)


func test_paused_produces_no_tick() -> void:
	var scale: TimeScale = TimeScale.new()
	scale.set_speed(TimeScale.Speed.PAUSED)
	assert_true(scale.is_paused())
	assert_eq(scale.consume(1000.0), 0)


func test_fractions_carry_over_between_frames() -> void:
	var scale: TimeScale = TimeScale.new()
	var total: int = 0
	for frame: int in 60 * 600:
		total += scale.consume(1.0 / 60.0)
	assert_eq(total, GameClock.TICKS_PER_DAY, "60 FPS pendant 10 minutes = exactement 1 jour.")


func test_negative_delta_is_ignored() -> void:
	var scale: TimeScale = TimeScale.new()
	assert_eq(scale.consume(-1.0), 0)
