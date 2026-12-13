class_name GraphicsController
extends Node
## Garde les paramètres graphiques de la partie : les charge au démarrage, les
## applique à la scène, puis les applique et les enregistre à chaque changement.

signal changed(settings: GraphicsSettings)

var store: GraphicsSettingsStore = GraphicsSettingsStore.new()
var _settings: GraphicsSettings
var _scene_root: Node
var _environment: Environment


func setup(scene_root: Node, environment: Environment) -> void:
	_scene_root = scene_root
	_environment = environment
	_settings = store.load_or_default(is_mobile())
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
	GraphicsApplier.apply(_settings, _scene_root.get_viewport(), _scene_root, _environment)
