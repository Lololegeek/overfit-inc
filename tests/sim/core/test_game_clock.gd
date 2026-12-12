extends GutTest


func test_starts_at_day_zero_midnight() -> void:
	var clock: GameClock = GameClock.new()
	assert_eq(clock.tick(), 0)
	assert_eq(clock.day(), 0)
	assert_eq(clock.hour(), 0)
	assert_eq(clock.minute(), 0)


func test_at_builds_day_hour_minute() -> void:
	var clock: GameClock = GameClock.at(2, 8, 30)
	assert_eq(clock.day(), 2)
	assert_eq(clock.hour(), 8)
	assert_eq(clock.minute(), 30)
	assert_eq(clock.tick(), 2 * GameClock.TICKS_PER_DAY + 8 * 60 + 30)


func test_advance_within_a_day_crosses_no_day() -> void:
	var clock: GameClock = GameClock.at(0, 8)
	assert_eq(clock.advance(60), 0)
	assert_eq(clock.hour(), 9)


func test_advance_reports_each_day_crossed() -> void:
	var clock: GameClock = GameClock.at(0, 23, 59)
	assert_eq(clock.advance(1), 1, "Minuit déclenche un changement de jour.")
	assert_eq(clock.day(), 1)
	assert_eq(clock.advance(GameClock.TICKS_PER_DAY * 3), 3)
	assert_eq(clock.day(), 4)


func test_format_is_one_based_day_with_padded_time() -> void:
	assert_eq(GameClock.at(2, 8, 5).format(), "Jour 3 · 08:05")


func test_round_trip_through_dict() -> void:
	var clock: GameClock = GameClock.at(5, 14, 42)
	var restored: GameClock = GameClock.from_dict(clock.to_dict())
	assert_eq(restored.tick(), clock.tick())


func test_ticks_until_later_the_same_day() -> void:
	assert_eq(GameClock.at(0, 6, 30).ticks_until(7), 30)


func test_ticks_until_wraps_to_next_morning() -> void:
	assert_eq(GameClock.at(0, 23, 0).ticks_until(7), 8 * GameClock.TICKS_PER_HOUR)


func test_ticks_until_the_current_minute_waits_a_full_day() -> void:
	assert_eq(GameClock.at(3, 7, 0).ticks_until(7), GameClock.TICKS_PER_DAY)


func test_day_fraction() -> void:
	assert_eq(GameClock.at(1, 0).day_fraction(), 0.0)
	assert_almost_eq(GameClock.at(1, 18).day_fraction(), 0.75, 0.0001)
