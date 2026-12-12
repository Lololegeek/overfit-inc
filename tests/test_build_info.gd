extends GutTest


func test_display_label_combines_name_and_version() -> void:
	var expected: String = "%s v%s" % [BuildInfo.game_name(), BuildInfo.version()]
	assert_eq(BuildInfo.display_label(), expected)


func test_game_name_matches_project() -> void:
	assert_eq(BuildInfo.game_name(), "Overfit Inc.")


func test_version_is_not_empty() -> void:
	assert_ne(BuildInfo.version(), "")
