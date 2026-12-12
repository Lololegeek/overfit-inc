extends GutTest


func test_register_declares_every_action_once() -> void:
	InputActions.register()
	InputActions.register()
	for action: StringName in InputActions.BINDINGS:
		assert_true(InputMap.has_action(action), "Action manquante : %s" % action)
		assert_eq(InputMap.action_get_events(action).size(), InputActions.BINDINGS[action].size())


func test_movement_uses_physical_keys() -> void:
	InputActions.register()
	var event: InputEventKey = InputMap.action_get_events(InputActions.MOVE_FORWARD)[0] as InputEventKey
	assert_eq(event.physical_keycode, KEY_W)
	assert_eq(event.keycode, KEY_NONE)
