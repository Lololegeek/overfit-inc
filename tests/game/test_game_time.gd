extends GutTest

var _time: GameTime


func before_each() -> void:
	_time = GameTime.new()
	add_child_autofree(_time)


func test_starts_on_day_one_morning() -> void:
	assert_eq(_time.clock.format(), "Jour 1 · 08:00")


func test_skip_to_next_morning_announces_the_new_day() -> void:
	watch_signals(EventBus)
	_time.clock = GameClock.at(0, 23, 30)
	assert_eq(_time.skip_to(7), 450)
	assert_eq(_time.clock.format(), "Jour 2 · 07:00")
	assert_signal_emitted_with_parameters(EventBus, "day_started", [1])


func test_toggle_pause_restores_previous_speed() -> void:
	_time.set_speed(TimeScale.Speed.X3)
	_time.toggle_pause()
	assert_eq(_time.speed(), TimeScale.Speed.PAUSED)
	_time.toggle_pause()
	assert_eq(_time.speed(), TimeScale.Speed.X3)


func test_paused_time_does_not_advance() -> void:
	_time.set_speed(TimeScale.Speed.PAUSED)
	var before: int = _time.clock.tick()
	_time._process(10.0)
	assert_eq(_time.clock.tick(), before)
