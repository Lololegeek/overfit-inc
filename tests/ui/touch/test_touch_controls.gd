extends GutTest
## Commandes tactiles : joystick, boutons et regard, sans vrai écran tactile.

var _controls: TouchControls


func before_each() -> void:
	_controls = TouchControls.new()
	add_child_autofree(_controls)


func after_each() -> void:
	_controls.joystick.release()
	Input.action_release(InputActions.INTERACT)


func test_joystick_pushed_forward_presses_move_forward() -> void:
	_controls.joystick.hold(Vector2(0, -TouchJoystick.RADIUS * 0.5))
	assert_true(Input.is_action_pressed(InputActions.MOVE_FORWARD))
	assert_almost_eq(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.5, 0.01)
	assert_false(Input.is_action_pressed(InputActions.MOVE_BACK))
	assert_false(Input.is_action_pressed(InputActions.SPRINT), "À mi-course on marche.")


func test_joystick_at_the_edge_sprints_and_release_stops() -> void:
	_controls.joystick.hold(Vector2(TouchJoystick.RADIUS * 2.0, 0))
	assert_true(Input.is_action_pressed(InputActions.MOVE_RIGHT))
	assert_true(Input.is_action_pressed(InputActions.SPRINT))
	_controls.joystick.release()
	assert_false(Input.is_action_pressed(InputActions.MOVE_RIGHT))
	assert_false(Input.is_action_pressed(InputActions.SPRINT))
	assert_eq(_controls.joystick.vector(), Vector2.ZERO)


func test_small_movement_stays_in_dead_zone() -> void:
	_controls.joystick.hold(Vector2(TouchJoystick.RADIUS * 0.05, 0))
	assert_eq(_controls.joystick.vector(), Vector2.ZERO)
	assert_false(Input.is_action_pressed(InputActions.MOVE_RIGHT))


func test_speed_button_asks_for_next_speed() -> void:
	watch_signals(_controls)
	_controls.speed_button.tap()
	assert_signal_emitted(_controls, "speed_cycle_requested")


func test_interact_button_sends_the_interact_action() -> void:
	assert_eq(_controls.interact_button.action, InputActions.INTERACT)
	watch_signals(_controls.interact_button)
	_controls.interact_button.tap()
	assert_signal_emitted(_controls.interact_button, "tapped")
	assert_false(_controls.interact_button.is_held())


func test_controls_hidden_without_a_walking_player() -> void:
	await wait_process_frames(2)
	assert_false(_controls.visible, "Sans joueur qui marche, rien ne s'affiche.")


func test_look_area_forwards_drag() -> void:
	watch_signals(_controls)
	_controls.look_area.looked.emit(Vector2(12, -4))
	assert_signal_emitted_with_parameters(_controls, "looked", [Vector2(12, -4)])


func test_view_and_horn_buttons_only_show_at_the_wheel() -> void:
	assert_false(_controls.view_button.visible, "à pied, rien de plus à l'écran")
	assert_eq(_controls.view_button.action, InputActions.CAR_VIEW)
	assert_eq(_controls.horn_button.action, InputActions.HORN)
	assert_false(_controls.view_button.get_rect().intersects(_controls.interact_button.get_rect()))
	assert_false(_controls.view_button.get_rect().intersects(_controls.horn_button.get_rect()))
	assert_false(_controls.horn_button.get_rect().intersects(_controls.interact_button.get_rect()))
