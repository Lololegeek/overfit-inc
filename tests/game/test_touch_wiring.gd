extends GutTest
## Ce que les commandes tactiles utilisent dans la scène de jeu : regarder
## sans souris capturée et faire tourner les vitesses du temps.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func test_look_turns_the_player_without_captured_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player: FirstPersonPlayer = _main.get_node("Player") as FirstPersonPlayer
	var before: float = player.rotation.y
	player.look(Vector2(120, 0))
	assert_ne(player.rotation.y, before, "Glisser le doigt tourne le joueur.")


func test_speed_cycle_goes_one_two_three_then_one() -> void:
	var time: GameTime = _main.get_node("GameTime") as GameTime
	time.set_speed(TimeScale.Speed.PAUSED)
	var expected: Array[TimeScale.Speed] = [TimeScale.Speed.X1, TimeScale.Speed.X2, TimeScale.Speed.X3, TimeScale.Speed.X1]
	for speed: TimeScale.Speed in expected:
		_main.call("_cycle_speed")
		assert_eq(time.speed(), speed)


func test_no_touch_controls_on_desktop() -> void:
	assert_false(TouchInput.is_enabled())
	assert_null(_main.get_node_or_null("TouchControls"))
