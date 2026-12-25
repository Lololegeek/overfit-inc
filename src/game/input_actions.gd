class_name InputActions
extends RefCounted
## Actions d'entrée du jeu, déclarées en code sur des touches physiques : la
## position WASD est la même en QWERTY et en AZERTY (ZQSD).

const MOVE_FORWARD: StringName = &"move_forward"
const MOVE_BACK: StringName = &"move_back"
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const SPRINT: StringName = &"sprint"
const INTERACT: StringName = &"interact"
const PAUSE_MENU: StringName = &"pause_menu"
const TIME_TOGGLE_PAUSE: StringName = &"time_toggle_pause"
const TIME_SPEED_1: StringName = &"time_speed_1"
const TIME_SPEED_2: StringName = &"time_speed_2"
const TIME_SPEED_3: StringName = &"time_speed_3"
const TOGGLE_FULLSCREEN: StringName = &"toggle_fullscreen"
const HORN: StringName = &"horn"
const CAR_VIEW: StringName = &"car_view"

const BINDINGS: Dictionary[StringName, Array] = {
	MOVE_FORWARD: [KEY_W, KEY_UP],
	MOVE_BACK: [KEY_S, KEY_DOWN],
	MOVE_LEFT: [KEY_A, KEY_LEFT],
	MOVE_RIGHT: [KEY_D, KEY_RIGHT],
	SPRINT: [KEY_SHIFT],
	INTERACT: [KEY_E],
	PAUSE_MENU: [KEY_ESCAPE],
	TIME_TOGGLE_PAUSE: [KEY_SPACE],
	TIME_SPEED_1: [KEY_1],
	TIME_SPEED_2: [KEY_2],
	TIME_SPEED_3: [KEY_3],
	TOGGLE_FULLSCREEN: [KEY_F11],
	HORN: [KEY_H],
	CAR_VIEW: [KEY_V],
}


## Déclare les actions manquantes. Sans effet si elles existent déjà.
static func register() -> void:
	for action: StringName in BINDINGS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: int in BINDINGS[action]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, event)
