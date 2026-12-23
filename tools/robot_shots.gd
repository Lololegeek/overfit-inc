extends Node
## Captures des robots de l'atelier dans la rue : une partie de démonstration
## (AppShotsDemo) avec plusieurs gammes, puis une photo de près de chaque
## gamme et une vue d'ensemble du trottoir.
## Usage : godot --path . --resolution 1280x720 tools/robot_shots.tscn -- <dossier> [hour]

const WARMUP_FRAMES: int = 30

var _main: Node
var _out: String = "user://robot_shots"
var _hour: int = 14


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.contains("/"):
			_out = arg
		elif arg.is_valid_int():
			_hour = int(arg)
	DirAccess.make_dir_recursive_absolute(_out)
	_main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	_main.set("show_title", false)
	add_child(_main)
	_run.call_deferred()


func _run() -> void:
	for frame: int in WARMUP_FRAMES:
		await get_tree().process_frame
	var session: GameSession = _main.get_node("GameSession") as GameSession
	AppShotsDemo.fill(session)
	(_main.get_node("GameTime") as GameTime).skip_to(_hour)
	var world: WorldController = _main.get_node("World") as WorldController
	world.fades = false
	(_main.get_node("Garage/Interactables/FrontDoor") as Interactable).interact()
	for frame: int in 20:
		await get_tree().process_frame
	var robots: StreetRobots = world.street_robots()
	var player: FirstPersonPlayer = _main.get_node("Player") as FirstPersonPlayer
	var seen: Dictionary[StringName, bool] = {}
	for robot: StreetRobot in robots.robots():
		if seen.has(robot.look):
			continue
		seen[robot.look] = true
		var street_root: Node3D = robots.get_parent() as Node3D
		var at: Vector3 = street_root.to_global(robot.position)
		# Depuis la chaussée (jamais dans un mur), un peu de biais.
		var road: float = -signf(robot.position.z) if absf(robot.position.z) > 0.5 else 1.0
		var reach: float = 6.5 if robot.look == &"mecha" else (2.6 if robot.look == &"wheels" else 3.4)
		var back: Vector3 = Vector3(reach * 0.6, 0, road * reach)
		player.teleport(Vector3(at.x, 0, at.z) + back, atan2(back.x, back.z))
		(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(-18.0 if robot.look != &"drone" else 20.0)
		robot.set_process(false)
		for frame: int in 8:
			await get_tree().process_frame
		await _shot("robot_%s_%02dh" % [robot.look, _hour])
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out.path_join(file_name + ".jpg"), 0.9)
	print("Capture : %s" % file_name)
