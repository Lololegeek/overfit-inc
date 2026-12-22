extends Node
## Captures de la rue et du garage, de jour (14 h) et de nuit (22 h), toujours
## depuis les mêmes points de vue, pour comparer avant et après un changement
## d'assets. Enregistre des PNG dans le dossier donné (user://shots sinon).
## Usage : godot --path . --resolution 1600x900 tools/street_shots.tscn -- [high] [dossier]

const WARMUP_FRAMES: int = 40
const SETTLE_FRAMES: int = 10
## Nom, position (repère de la rue), cap et tangage en degrés.
const VIEWS: Array = [
	["rue_garage", Vector3(-8, 1.7, 7.0), -90.0, -3.0],
	["rue_vers_est", Vector3(-40, 1.7, 0.0), -90.0, -3.0],
	["rue_vers_ouest", Vector3(40, 1.7, 0.0), 90.0, -3.0],
	["trottoir_nord", Vector3(-20, 1.7, -5.5), -70.0, 0.0],
	["trottoir_sud", Vector3(10, 1.7, 6.0), 110.0, 0.0],
	["kebab", Vector3(-31, 1.7, -3.5), 0.0, -10.0],
	["squat", Vector3(56.5, 1.7, 4.0), 180.0, -5.0],
	["tour", Vector3(62, 1.7, -4.0), 0.0, 10.0],
]
const HOURS: Array[int] = [14, 22]
## Vues du garage (repère du garage, avant de sortir), à la première heure.
const GARAGE_VIEWS: Array = [
	["garage_vers_porte", Vector3(1.5, 1.7, -1.9), 180.0, -8.0],
	["garage_vers_lit", Vector3(2.4, 1.7, -2.6), 150.0, -12.0],
	["garage_vers_bureau", Vector3(-2.3, 1.7, 3.0), -36.0, -10.0],
]

var _main: Node
var _frame: int = 0
var _out: String = "user://shots"
var _hour_index: int = 0
var _view: int = -1
var _wait: int = 0
var _busy: bool = false
var _garage_view: int = -1


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.contains("/"):
			_out = arg
	DirAccess.make_dir_recursive_absolute(_out)
	_main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	_main.set("show_title", false)
	add_child(_main)


func _process(_delta: float) -> void:
	_frame += 1
	if _busy:
		return
	if _frame == 4:
		_apply_preset()
		(_main.get_node("GameTime") as GameTime).skip_to(HOURS[0])
	if _frame < WARMUP_FRAMES:
		return
	if _frame == WARMUP_FRAMES:
		_shoot_then("garage_dedans_%02dh" % HOURS[0], _next_garage_view)
		return
	if _garage_view >= 0 and _garage_view < GARAGE_VIEWS.size():
		_wait += 1
		if _wait < SETTLE_FRAMES:
			return
		_shoot_then("%s_%02dh" % [GARAGE_VIEWS[_garage_view][0], HOURS[0]], _next_garage_view)
		return
	if _view < 0:
		_next_view()
		return
	_wait += 1
	if _wait < SETTLE_FRAMES:
		return
	_shoot_then("%s_%02dh" % [VIEWS[_view][0], HOURS[_hour_index]], _next_view)


func _next_garage_view() -> void:
	_garage_view += 1
	if _garage_view >= GARAGE_VIEWS.size():
		_open_door()
		return
	var view: Array = GARAGE_VIEWS[_garage_view]
	var player: FirstPersonPlayer = _main.get_node("Player")
	player.teleport((view[1] as Vector3) - Vector3(0, 1.7, 0), deg_to_rad(view[2]))
	(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(view[3])
	_wait = 0


func _open_door() -> void:
	(_main.get_node("Garage/Interactables/FrontDoor") as Interactable).interact()
	_frame = WARMUP_FRAMES + 1


func _shoot_then(file_name: String, next: Callable) -> void:
	_busy = true
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_jpg(_out.path_join(file_name + ".jpg"), 0.88)
	print("Capture : %s (%d ms)" % [file_name, Time.get_ticks_msec()])
	_busy = false
	next.call()


func _next_view() -> void:
	_view += 1
	if _view >= VIEWS.size():
		_hour_index += 1
		if _hour_index >= HOURS.size():
			print("GPU : %s · %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
			get_tree().quit()
			return
		(_main.get_node("GameTime") as GameTime).skip_to(HOURS[_hour_index])
		_view = 0
	var view: Array = VIEWS[_view]
	var player: FirstPersonPlayer = _main.get_node("Player")
	player.teleport(WorldZones.STREET_ORIGIN + (view[1] as Vector3) - Vector3(0, 1.7, 0), deg_to_rad(view[2]))
	(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(view[3])
	_wait = 0


## Préréglage graphique demandé en argument, sans toucher aux réglages du joueur.
func _apply_preset() -> void:
	var names: Dictionary[String, GraphicsSettings.Preset] = {
		"low": GraphicsSettings.Preset.LOW, "medium": GraphicsSettings.Preset.MEDIUM,
		"high": GraphicsSettings.Preset.HIGH, "ultra": GraphicsSettings.Preset.ULTRA,
	}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty() or not names.has(args[0]):
		return
	var settings: GraphicsSettings = GraphicsSettings.from_preset(names[args[0]])
	settings.window_mode = GraphicsSettings.WindowMode.WINDOWED
	var world: WorldEnvironment = null
	for node: Node in _main.find_children("*", "WorldEnvironment", true, false):
		world = node as WorldEnvironment
	GraphicsApplier.apply(settings, get_viewport(), _main, world.environment if world != null else null)
