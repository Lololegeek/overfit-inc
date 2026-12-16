extends GutTest
## Écran de démarrage : ce qu'il transmet à la scène de jeu ne sert qu'une fois,
## et la scène de jeu applique le choix fait sur l'écran titre.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")


func after_each() -> void:
	BootHandoff.take_choice()
	BootHandoff.take_data()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func test_values_are_taken_once() -> void:
	var data: GameData = GameData.load_all()
	BootHandoff.give_data(data)
	BootHandoff.choose(BootHandoff.LOAD, 3)
	assert_eq(BootHandoff.take_data(), data)
	assert_null(BootHandoff.take_data())
	assert_eq(BootHandoff.take_choice(), BootHandoff.LOAD)
	assert_eq(BootHandoff.slot(), 3)
	assert_eq(BootHandoff.take_choice(), BootHandoff.NONE)


func test_the_game_scene_reuses_the_boot_data() -> void:
	var data: GameData = GameData.load_all()
	BootHandoff.give_data(data)
	var main: Node3D = MAIN_SCENE.instantiate() as Node3D
	main.set("show_title", false)
	add_child_autofree(main)
	await wait_physics_frames(2)
	assert_eq((main.get_node("GameSession") as GameSession).data, data)


func test_the_game_scene_starts_the_sandbox_chosen_on_the_boot_title() -> void:
	BootHandoff.choose(BootHandoff.SANDBOX)
	var main: Node3D = MAIN_SCENE.instantiate() as Node3D
	add_child_autofree(main)
	await wait_physics_frames(3)
	var session: GameSession = main.get_node("GameSession") as GameSession
	assert_true(session.company.sandbox)
	assert_false((main.get_node("TitleScreen") as TitleScreen).visible, "Pas de deuxième écran titre.")
