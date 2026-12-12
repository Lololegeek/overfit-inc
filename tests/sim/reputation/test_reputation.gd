extends GutTest


func test_change_is_clamped_and_returns_applied_delta() -> void:
	var reputation: Reputation = Reputation.new(98.0)
	assert_almost_eq(reputation.change(5.0), 2.0, 0.0001)
	assert_eq(reputation.value(), Reputation.MAX)
	reputation = Reputation.new(1.0)
	assert_almost_eq(reputation.change(-5.0), -1.0, 0.0001)
	assert_eq(reputation.value(), Reputation.MIN)


func test_labels_follow_value() -> void:
	assert_eq(Reputation.new(0.0).label(), "Inconnue")
	assert_eq(Reputation.new(30.0).label(), "Reconnue")
	assert_eq(Reputation.new(90.0).label(), "Incontournable")


func test_round_trip() -> void:
	assert_eq(Reputation.from_dict(Reputation.new(42.5).to_dict()).value(), 42.5)
