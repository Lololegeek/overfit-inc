class_name GraphicsSettingsStore
extends RefCounted
## Lecture et écriture des paramètres graphiques dans un fichier de réglages du
## joueur (`user://`), indépendant des sauvegardes de partie.

const DEFAULT_PATH: String = "user://settings.cfg"
const SECTION: String = "graphics"
## Le même ordinateur joue sur écran et au casque : chacun garde ses réglages.
const TETHERED_SECTION: String = "graphics_headset"

var path: String


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path


static func section() -> String:
	return TETHERED_SECTION if VrMode.tethered else SECTION


## Réglages enregistrés, ou ceux par défaut de la plateforme s'il n'y en a pas.
func load_or_default(is_mobile: bool) -> GraphicsSettings:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK or not config.has_section(section()):
		return GraphicsSettings.default_for(is_mobile)
	var values: Dictionary = {}
	for key: String in config.get_section_keys(section()):
		values[key] = config.get_value(section(), key)
	return GraphicsSettings.from_dict(values)


func save(settings: GraphicsSettings) -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.load(path)
	var values: Dictionary = settings.to_dict()
	for key: String in values:
		config.set_value(section(), key, values[key])
	return config.save(path)
