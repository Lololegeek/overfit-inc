extends Node
## Captures de l'étagère des prototypes de gadgets IA dans le garage : une
## partie de démonstration (AppShotsDemo) complétée jusqu'à six gadgets, puis
## une vue d'ensemble et une vue de près.
## Usage : godot --path . --resolution 1280x720 tools/gadget_shots.tscn -- <dossier>

const WARMUP_FRAMES: int = 30
## [nom, position du joueur (repère du garage), cap en degrés, inclinaison].
const VIEWS: Array[Array] = [
	["etagere_gadgets", Vector3(1.05, 0, -0.45), -90.0, -6.0],
	["etagere_gadgets_pres", Vector3(1.85, 0, -0.42), -90.0, -12.0],
]
const EXTRA: Array[Array] = [
	["Veilleuse Mamie", &"veilleuse", [&"micro"]],
	["Badge Espion", &"broche", [&"camera", &"reseau"]],
	["Bague Bzzz", &"bague", [&"camera"]],
]

var _main: Node
var _out: String = "user://gadget_shots"


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.contains("/"):
			_out = arg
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
	var company: Company = session.company
	for entry: Array in EXTRA:
		var options: Array[StringName] = []
		options.assign(entry[2])
		GadgetDesk.design(company, entry[0], entry[1], options, company.store.assistants[0].id, 9900, 0)
	session.changed.emit()
	var player: FirstPersonPlayer = _main.get_node("Player") as FirstPersonPlayer
	for view: Array in VIEWS:
		player.teleport(view[1], deg_to_rad(view[2]))
		(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(view[3])
		for frame: int in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_out.path_join("%s.jpg" % view[0]), 0.9)
		print("Capture : %s" % view[0])
	get_tree().quit()
