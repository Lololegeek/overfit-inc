extends GutTest


func _draw_sequence(rng: RngService, count: int) -> Array[float]:
	var values: Array[float] = []
	for i: int in count:
		values.append(rng.next_float())
	return values


func test_same_seed_gives_same_sequence() -> void:
	assert_eq(_draw_sequence(RngService.new(42), 20), _draw_sequence(RngService.new(42), 20))


func test_different_seeds_give_different_sequences() -> void:
	assert_ne(_draw_sequence(RngService.new(1), 20), _draw_sequence(RngService.new(2), 20))


func test_round_trip_resumes_the_exact_sequence() -> void:
	var rng: RngService = RngService.new(1234)
	_draw_sequence(rng, 7)
	var restored: RngService = RngService.from_dict(JSON.parse_string(JSON.stringify(rng.to_dict())))
	assert_eq(_draw_sequence(restored, 10), _draw_sequence(rng, 10), "La sauvegarde doit reprendre la séquence exacte.")


func test_large_seed_survives_json() -> void:
	var rng: RngService = RngService.new(9007199254740993)
	var restored: RngService = RngService.from_dict(JSON.parse_string(JSON.stringify(rng.to_dict())))
	assert_eq(restored.seed_value(), 9007199254740993)


func test_chance_bounds() -> void:
	var rng: RngService = RngService.new(7)
	for i: int in 100:
		assert_false(rng.chance(0.0))
		assert_true(rng.chance(1.0))


func test_chance_frequency_is_close_to_probability() -> void:
	var rng: RngService = RngService.new(99)
	var hits: int = 0
	for i: int in 10000:
		if rng.chance(0.3):
			hits += 1
	assert_between(hits, 2800, 3200)


func test_int_range_is_inclusive() -> void:
	var rng: RngService = RngService.new(5)
	var seen: Dictionary[int, bool] = {}
	for i: int in 500:
		seen[rng.next_int_range(1, 3)] = true
	assert_eq(seen.keys().size(), 3)
	assert_true(seen.has(1) and seen.has(3))


func test_normal_with_zero_deviation_returns_mean() -> void:
	assert_eq(RngService.new(3).next_normal(5.0, 0.0), 5.0)
