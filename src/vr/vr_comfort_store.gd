class_name VrComfortStore
extends RefCounted
## Garde les réglages du casque dans le fichier de réglages du joueur, à côté
## de ceux des graphismes.

const SECTION: String = "headset"


static func open(path: String = GraphicsSettingsStore.DEFAULT_PATH) -> VrComfort:
	var comfort: VrComfort = VrComfort.new()
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) == OK and config.has_section(SECTION):
		var values: Dictionary = {}
		for key: String in config.get_section_keys(SECTION):
			values[key] = config.get_value(SECTION, key)
		comfort.read(values)
	return comfort


static func save(comfort: VrComfort, path: String = GraphicsSettingsStore.DEFAULT_PATH) -> Error:
	var config: ConfigFile = ConfigFile.new()
	config.load(path)
	var values: Dictionary = comfort.to_dict()
	for key: String in values:
		config.set_value(SECTION, key, values[key])
	return config.save(path)
