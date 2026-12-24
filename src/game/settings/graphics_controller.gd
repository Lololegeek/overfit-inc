class_name GraphicsController
extends Node
## Garde les paramètres graphiques de la partie : les charge au démarrage, les
## applique à la scène, puis les applique et les enregistre à chaque changement.

signal changed(settings: GraphicsSettings)

var store: GraphicsSettingsStore = GraphicsSettingsStore.new()
var _settings: GraphicsSettings
var _scene_root: Node
var _environment: Environment


func _ready() -> void:
	# F11 marche aussi dans les menus et quand le jeu est en pause.
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if _settings != null and event.is_action_pressed(InputActions.TOGGLE_FULLSCREEN):
		get_viewport().set_input_as_handled()
		toggle_fullscreen()


## Bascule entre fenêtre et plein écran (F11).
func toggle_fullscreen() -> void:
	var settings: GraphicsSettings = current()
	settings.window_mode = GraphicsSettings.WindowMode.WINDOWED \
			if settings.window_mode != GraphicsSettings.WindowMode.WINDOWED else GraphicsSettings.WindowMode.FULLSCREEN
	change(settings)


func setup(scene_root: Node, environment: Environment) -> void:
	_scene_root = scene_root
	_environment = environment
	_settings = store.load_or_default(is_mobile() or VrMode.active)
	_apply()


static func is_mobile() -> bool:
	return OS.has_feature("mobile")


func current() -> GraphicsSettings:
	return _settings.duplicate_settings()


func change(settings: GraphicsSettings) -> void:
	_settings = settings.duplicate_settings()
	_apply()
	var error: Error = store.save(_settings)
	if error != OK:
		push_warning("Paramètres graphiques non enregistrés (erreur %d)." % error)
	changed.emit(current())


## Applique les ombres choisies à une partie de la scène construite plus tard
## (la rue, un bureau visité pour la première fois).
func apply_to(root: Node) -> void:
	if _settings != null:
		GraphicsApplier.apply_shadows(_settings.shadows, root)


func _apply() -> void:
	var viewport: Viewport = VrMode.eyes if VrMode.active else _scene_root.get_viewport()
	GraphicsApplier.apply(_settings, viewport, _scene_root, _environment)
