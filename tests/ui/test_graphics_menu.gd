extends GutTest
## Intégration : l'écran Graphismes du menu pause applique et enregistre les
## réglages dans la scène de jeu.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")
const PATH: String = "user://test_graphics_menu.cfg"

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	(_main.get_node("Graphics") as GraphicsController).store = GraphicsSettingsStore.new(PATH)


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	Engine.max_fps = 0
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _menu() -> PauseMenu:
	return _main.get_node("PauseMenu") as PauseMenu


func test_low_preset_turns_off_shadows_and_is_saved() -> void:
	var menu: PauseMenu = _menu()
	(menu.find_child("GraphicsButton", true, false) as Button).pressed.emit()
	assert_true(menu.graphics_panel().visible)
	menu.graphics_panel().choose(GraphicsSettingsPanel.PRESET, GraphicsSettings.Preset.LOW)
	var sun: DirectionalLight3D = _main.get_node("Garage/Lights/WindowSun") as DirectionalLight3D
	assert_false(sun.shadow_enabled)
	assert_almost_eq(_main.get_viewport().scaling_3d_scale, GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW).render_scale, 0.001)
	var saved: GraphicsSettings = GraphicsSettingsStore.new(PATH).load_or_default(false)
	assert_eq(saved.preset, GraphicsSettings.Preset.LOW)
	menu.graphics_panel().choose(GraphicsSettingsPanel.PRESET, GraphicsSettings.Preset.HIGH)
	assert_true(sun.shadow_enabled, "Repasser en Élevé rallume les ombres.")
	assert_almost_eq(_main.get_viewport().scaling_3d_scale, 1.0, 0.001)


func test_detail_change_switches_to_custom() -> void:
	var panel: GraphicsSettingsPanel = _menu().graphics_panel()
	panel.choose(GraphicsSettingsPanel.MSAA, 2)
	assert_eq(panel.current_settings().preset, GraphicsSettings.Preset.CUSTOM)
	assert_eq(panel.current_settings().msaa, 4)


func test_volume_change_keeps_the_preset() -> void:
	var panel: GraphicsSettingsPanel = _menu().graphics_panel()
	var before: GraphicsSettings.Preset = panel.current_settings().preset
	panel.choose(GraphicsSettingsPanel.VOLUME, 0)
	assert_eq(panel.current_settings().volume, 0.0)
	assert_eq(panel.current_settings().preset, before)
	panel.choose(GraphicsSettingsPanel.VOLUME, GraphicsSettings.VOLUMES.size() - 1)


func test_back_returns_to_the_pause_card() -> void:
	var menu: PauseMenu = _menu()
	menu.show_graphics()
	(menu.graphics_panel().find_child("Back", true, false) as Button).pressed.emit()
	assert_false(menu.graphics_panel().visible)
	assert_true((menu.get_node("Center/Card") as Control).visible)
