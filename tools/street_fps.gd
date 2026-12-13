extends Node
## Mesure de performance de la rue : entre dans la rue, se place à plusieurs
## endroits, mesure pendant quelques secondes (synchro verticale coupée) et
## affiche images par seconde, temps d'image, appels de dessin et primitives.
## Usage : godot --path . --resolution 1920x1080 tools/street_fps.tscn [-- low|medium|high|ultra]
## Le cas téléphone : ajouter --rendering-method gl_compatibility et « -- medium ».

const WARMUP_FRAMES: int = 150
const SETTLE_SECONDS: float = 1.0
const MEASURE_SECONDS: float = 4.0
## Nom, position (repère de la rue), cap et tangage en degrés.
const VIEWS: Array = [
	["garage", Vector3(-8, 1.7, 7.0), -90.0, -3.0],
	["rue_vers_est", Vector3(-40, 1.7, 0.0), -90.0, -3.0],
	["rue_vers_ouest", Vector3(40, 1.7, 0.0), 90.0, -3.0],
	["kebab", Vector3(-31, 1.7, -3.5), 0.0, -10.0],
	["squat", Vector3(56.5, 1.7, 4.0), 180.0, -5.0],
	["tour", Vector3(62, 1.7, -4.0), 0.0, 10.0],
]

var _main: Node
var _frame: int = 0
var _view: int = -1
var _elapsed: float = 0.0
var _frames: int = 0
var _worst: float = 0.0
var _draw_calls: int = 0
var _primitives: int = 0
var _rows: PackedStringArray = []


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	_main = (load("res://src/game/main.tscn") as PackedScene).instantiate()
	_main.set("show_title", false)
	add_child(_main)


func _process(delta: float) -> void:
	_frame += 1
	if _frame == 4:
		_apply_preset()
	if _frame == 5:
		(_main.get_node("GameTime") as GameTime).skip_to(14)
		(_main.get_node("Garage/Interactables/FrontDoor") as Interactable).interact()
	if _frame < WARMUP_FRAMES:
		return
	if _view < 0:
		_next_view()
		return
	_elapsed += delta
	if _elapsed < SETTLE_SECONDS:
		return
	_frames += 1
	_worst = maxf(_worst, delta)
	_draw_calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_primitives += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	if _elapsed >= SETTLE_SECONDS + MEASURE_SECONDS:
		_report()
		_next_view()


## Préréglage graphique demandé en argument (le réglage du joueur sinon),
## synchro verticale et limite d'images coupées pour mesurer.
func _apply_preset() -> void:
	var names: Dictionary[String, GraphicsSettings.Preset] = {
		"low": GraphicsSettings.Preset.LOW, "medium": GraphicsSettings.Preset.MEDIUM,
		"high": GraphicsSettings.Preset.HIGH, "ultra": GraphicsSettings.Preset.ULTRA,
	}
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty() and names.has(args[0]):
		# Appliqué sans passer par GraphicsController : rien n'est enregistré,
		# les réglages du joueur restent intacts.
		var settings: GraphicsSettings = GraphicsSettings.from_preset(names[args[0]])
		settings.vsync = false
		settings.max_fps = 0
		settings.window_mode = GraphicsSettings.WindowMode.WINDOWED
		var world: WorldEnvironment = _main.find_child("*", true, false) as WorldEnvironment
		for node: Node in _main.find_children("*", "WorldEnvironment", true, false):
			world = node as WorldEnvironment
		GraphicsApplier.apply(settings, get_viewport(), _main, world.environment if world != null else null)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("Préréglage : %s" % (args[0] if not args.is_empty() else "joueur"))


func _next_view() -> void:
	_view += 1
	if _view >= VIEWS.size():
		print("\n".join(_rows))
		print("GPU : %s · %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
		get_tree().quit()
		return
	var view: Array = VIEWS[_view]
	var player: FirstPersonPlayer = _main.get_node("Player")
	player.teleport(WorldZones.STREET_ORIGIN + (view[1] as Vector3) - Vector3(0, 1.7, 0), deg_to_rad(view[2]))
	(player.get_node("Head") as Node3D).rotation.x = deg_to_rad(view[3])
	_elapsed = 0.0
	_frames = 0
	_worst = 0.0
	_draw_calls = 0
	_primitives = 0


func _report() -> void:
	var count: int = maxi(1, _frames)
	var average_ms: float = MEASURE_SECONDS * 1000.0 / count
	if _rows.is_empty():
		_rows.append("%-16s %8s %9s %9s %8s %11s" % ["Vue", "IPS", "moy. ms", "pire ms", "dessins", "primitives"])
	_rows.append("%-16s %8.0f %9.2f %9.2f %8d %11d" % [VIEWS[_view][0], count / MEASURE_SECONDS, average_ms,
			_worst * 1000.0, _draw_calls / count, _primitives / count])
