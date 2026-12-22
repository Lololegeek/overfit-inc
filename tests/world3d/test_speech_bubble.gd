extends GutTest


func test_bubble_wraps_the_line_and_hides_when_silent() -> void:
	var label: SpeechBubble = autofree(SpeechLabel.make(2.0, "Pardon."))
	var short: Vector2 = label.bubble_size()
	assert_gt(short.x, 0.0, "Un fond derrière la phrase.")
	label.say("Laissez passer, j'ai un stand-up à 14 h... à 14 h 02 maintenant.")
	assert_gt(label.bubble_size().x, short.x, "Le fond s'élargit avec la phrase.")
	label.say("")
	assert_eq(label.bubble_size(), Vector2.ZERO, "Pas de bulle vide.")
	assert_false(label.no_depth_test, "Cachée derrière les murs.")
	assert_gt(label.visibility_range_end, 0.0, "Invisible de trop loin.")
