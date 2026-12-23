extends GutTest
## Intégration : l'appli RoboFab du PC, de la conception d'un robot à sa
## fabrication, dans la scène de jeu complète.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _session() -> GameSession:
	return _main.get_node("GameSession") as GameSession


func _overlay() -> ComputerOverlay:
	return _main.get_node("ComputerOverlay") as ComputerOverlay


func test_design_then_build_a_robot() -> void:
	var window: OsWindow = _overlay().open_app(OsApps.ROBOFAB)
	await wait_process_frames(2)
	var create: Button = window.find_child("Create", true, false) as Button
	assert_not_null(create, "Le formulaire propose de créer une gamme.")
	var preview: Label = window.find_child("Preview", true, false) as Label
	assert_string_contains(preview.text, "par robot et par jour")
	create.pressed.emit()
	await wait_process_frames(2)
	var robots: Robots = _session().company.robots
	assert_eq(robots.lines.size(), 1, "La gamme est créée avec le premier corps et le meilleur cerveau.")
	var line: RobotLine = robots.lines[0]
	var build: Button = window.find_child("Build_%d_1" % line.id, true, false) as Button
	assert_not_null(build)
	build.pressed.emit()
	assert_eq(line.building(), 1, "Un robot part en fabrication.")
