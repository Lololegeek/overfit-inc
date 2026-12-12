extends GutTest


func test_pick_returns_one_of_the_lines() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var line: String = InteractionMessages.pick(&"power_box", rng)
	assert_true(InteractionMessages.LINES[&"power_box"].has(line))


func test_unknown_action_has_no_line() -> void:
	assert_eq(InteractionMessages.pick(&"teleport", RandomNumberGenerator.new()), "")
