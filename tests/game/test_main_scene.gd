extends GutTest
## Intégration : la scène de jeu complète réagit aux interactions du garage.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	add_child_autofree(_main)
	await wait_physics_frames(2)


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _time() -> GameTime:
	return _main.get_node("GameTime") as GameTime


func _player() -> FirstPersonPlayer:
	return _main.get_node("Player") as FirstPersonPlayer


func _interactable(node_name: String) -> Interactable:
	return _main.get_node("Garage/Interactables/" + node_name) as Interactable


func test_sleeping_in_bed_skips_to_next_morning() -> void:
	_interactable("Bed").interact()
	await wait_until(func() -> bool: return _player().is_walking() and _time().clock.day() == 1, 5.0)
	assert_eq(_time().clock.day(), 1)
	assert_eq(_time().clock.hour(), 7)


func test_using_the_computer_seats_the_player_then_stands_up() -> void:
	_interactable("Computer").interact()
	assert_eq(_player().state(), FirstPersonPlayer.State.SEATED)
	assert_true((_main.get_node("ComputerOverlay") as ComputerOverlay).visible)
	var escape: InputEventAction = InputEventAction.new()
	escape.action = InputActions.PAUSE_MENU
	escape.pressed = true
	_main._unhandled_input(escape)
	await wait_until(func() -> bool: return _player().is_walking(), 3.0)
	assert_true(_player().is_walking())
	assert_false((_main.get_node("ComputerOverlay") as ComputerOverlay).visible)


func test_flavor_interaction_shows_a_message() -> void:
	_interactable("PowerBox").interact()
	var toast: Label = _main.get_node("GameHud/Toast") as Label
	assert_true(InteractionMessages.LINES[&"power_box"].has(toast.text))


func test_player_cannot_walk_through_walls() -> void:
	var player: FirstPersonPlayer = _player()
	player.global_position = Vector3(0.0, 0.05, -3.0)
	player.velocity = Vector3(0.0, 0.0, -20.0)
	await wait_physics_frames(10)
	assert_gt(player.global_position.z, -3.5, "Le mur du fond doit arrêter le joueur.")
