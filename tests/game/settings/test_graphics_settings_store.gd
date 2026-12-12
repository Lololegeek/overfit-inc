extends GutTest
## Enregistrement des paramètres graphiques dans le fichier de réglages.

const PATH: String = "user://test_graphics_store.cfg"


func after_each() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_missing_file_gives_platform_default() -> void:
	var store: GraphicsSettingsStore = GraphicsSettingsStore.new(PATH)
	assert_true(store.load_or_default(true).equals(GraphicsSettings.default_for(true)))


func test_saved_settings_load_back() -> void:
	var store: GraphicsSettingsStore = GraphicsSettingsStore.new(PATH)
	var settings: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW)
	settings.max_fps = 60
	assert_eq(store.save(settings), OK)
	assert_true(store.load_or_default(false).equals(settings))
