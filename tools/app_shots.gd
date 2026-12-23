extends Node
## Captures des applications du PC (Overfit OS), pour vérifier une page à
## l'écran. Avec « demo », la partie reçoit de l'argent, un palier et quelques
## robots, pour montrer des pages remplies.
## Usage : godot --path . --resolution 1280x720 tools/app_shots.tscn -- <dossier> [demo] <appli> [appli…]

const WARMUP_FRAMES: int = 30
const SETTLE_FRAMES: int = 12

var _main: Node
var _out: String = "user://app_shots"
var _apps: Array[StringName] = []
var _demo: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.contains("/"):
			_out = arg
		elif arg == "demo":
			_demo = true
		else:
			_apps.append(StringName(arg))
	DirAccess.make_dir_recursive_absolute(_out)
	_main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	_main.set("show_title", false)
	add_child(_main)
	_run.call_deferred()


func _run() -> void:
	for frame: int in WARMUP_FRAMES:
		await get_tree().process_frame
	var session: GameSession = _main.get_node("GameSession") as GameSession
	if _demo:
		AppShotsDemo.fill(session)
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()
	var overlay: ComputerOverlay = _main.get_node("ComputerOverlay") as ComputerOverlay
	for app_id: StringName in _apps:
		var window: OsWindow = overlay.open_app(app_id)
		for frame: int in SETTLE_FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_out.path_join("%s.jpg" % app_id), 0.9)
		print("Capture : %s" % app_id)
		if window != null:
			window.queue_free()
		await get_tree().process_frame
	get_tree().quit()
