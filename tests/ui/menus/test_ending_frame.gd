extends GutTest
## Cadre des écrans de fin : sur un petit écran, le contenu défile et les
## boutons restent dans l'écran.


func _frame_in(screen: Vector2i) -> EndingFrame:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = screen
	add_child_autofree(viewport)
	var frame: EndingFrame = EndingFrame.create(viewport, StyleBoxEmpty.new(), 500)
	for i: int in 12:
		var block: Control = Control.new()
		block.custom_minimum_size = Vector2(400, 80)
		frame.content.add_child(block)
	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(300, 50)
	frame.footer.add_child(button)
	return frame


func test_small_screen_scrolls_and_keeps_buttons_on_screen() -> void:
	var frame: EndingFrame = _frame_in(Vector2i(800, 450))
	await wait_physics_frames(3)
	frame.fit()
	assert_true(frame.is_scrolling(), "Le contenu défile sur un petit écran.")
	assert_lte(frame.get_combined_minimum_size().y, 450.0, "La carte, boutons compris, tient dans l'écran.")


func test_big_screen_shows_everything() -> void:
	var frame: EndingFrame = _frame_in(Vector2i(1600, 1400))
	await wait_physics_frames(3)
	frame.fit()
	assert_false(frame.is_scrolling())
