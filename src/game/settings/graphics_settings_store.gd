class_name GraphicsSettingsStore
extends RefCounted
## Lecture et écriture des paramètres graphiques dans un fichier de réglages du
## joueur (`user://`), indépendant des sauvegardes de partie.

const DEFAULT_PATH: String = "user://settings.cfg"
const SECTION: String = "graphics"

var path: String


func _init(file_path: String = DEFAULT_PATH) -> void:
	path = file_path


## Réglages enregistrés, ou ceux par défaut de la plateforme s'il n'y en a pas.
func load_or_default(is_mobile: bool) -> GraphicsSettings:
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK or not config.has_section(SECTION):
		return GraphicsSettings.default_for(is_mobile)
	var values: Dictionary = {}
	for key: String in config.get_section_keys(SECTION):
		values[key] = config.get_value(SECTION, key)
	return GraphicsSettings.from_dict(values)


func save(settings: GraphicsSettings) -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.load(path)
	var values: Dictionary = settings.to_dict()
	for key: String in values:
		config.set_value(SECTION, key, values[key])
	return config.save(path)
