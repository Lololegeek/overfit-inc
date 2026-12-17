extends GutTest
## Paramètres graphiques : préréglages, valeurs par défaut et relecture.


func test_presets_scale_down_from_high_to_low() -> void:
	var low: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW)
	var high: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.HIGH)
	assert_lt(low.render_scale, high.render_scale)
	assert_eq(low.shadows, GraphicsSettings.Shadows.OFF)
	assert_eq(high.shadows, GraphicsSettings.Shadows.ALL)
	assert_false(low.glow)


func test_mobile_default_is_lighter_and_capped() -> void:
	var mobile: GraphicsSettings = GraphicsSettings.default_for(true)
	var desktop: GraphicsSettings = GraphicsSettings.default_for(false)
	assert_eq(mobile.preset, GraphicsSettings.Preset.MEDIUM)
	assert_eq(mobile.max_fps, 30)
	assert_eq(desktop.preset, GraphicsSettings.Preset.HIGH)
	assert_eq(desktop.max_fps, 0)
	assert_gt(mobile.ui_scale, 1.0, "Interface plus grande sur téléphone.")
	assert_eq(desktop.ui_scale, 1.0)


func test_dict_round_trip_keeps_every_value() -> void:
	var settings: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW)
	settings.preset = GraphicsSettings.Preset.CUSTOM
	settings.msaa = 4
	settings.max_fps = 60
	settings.vsync = false
	assert_true(GraphicsSettings.from_dict(settings.to_dict()).equals(settings))


func test_invalid_values_snap_to_allowed_choices() -> void:
	var settings: GraphicsSettings = GraphicsSettings.from_dict({
		"preset": 42, "render_scale": 0.3, "msaa": 3, "shadows": -1, "max_fps": 144,
	})
	assert_eq(settings.preset, GraphicsSettings.Preset.CUSTOM)
	assert_eq(settings.render_scale, 0.5)
	assert_true(GraphicsSettings.MSAA_LEVELS.has(settings.msaa))
	assert_eq(settings.shadows, GraphicsSettings.Shadows.OFF)
	assert_eq(settings.max_fps, 0)


func test_ultra_turns_on_every_effect() -> void:
	var ultra: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.ULTRA)
	assert_eq(ultra.msaa, 4)
	assert_eq(ultra.screen_aa, GraphicsSettings.ScreenAA.TAA)
	assert_true(ultra.ambient_occlusion)
	assert_true(ultra.indirect_light)
	assert_true(ultra.volumetric_fog)
	assert_false(GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW).ambient_occlusion)


func test_desktop_starts_in_fullscreen_and_window_mode_round_trips() -> void:
	var settings: GraphicsSettings = GraphicsSettings.default_for(false)
	assert_eq(settings.window_mode, GraphicsSettings.WindowMode.FULLSCREEN)
	settings.window_mode = GraphicsSettings.WindowMode.EXCLUSIVE
	settings.screen_aa = GraphicsSettings.ScreenAA.TAA
	assert_true(GraphicsSettings.from_dict(settings.to_dict()).equals(settings))


func test_old_custom_preset_value_stays_custom() -> void:
	assert_eq(GraphicsSettings.from_dict({"preset": 3}).preset, GraphicsSettings.Preset.CUSTOM)


func test_volume_is_kept_by_presets_and_snapped() -> void:
	var settings: GraphicsSettings = GraphicsSettings.from_dict({"volume": 0.3})
	assert_eq(settings.volume, 0.25)
	settings.apply_preset(GraphicsSettings.Preset.LOW)
	assert_eq(settings.volume, 0.25, "Un préréglage graphique ne touche pas au son.")
	assert_eq(GraphicsSettings.from_dict({}).volume, 1.0)
	assert_eq(GraphicsSettings.from_dict(settings.to_dict()).volume, 0.25)


func test_audio_volume_mutes_at_zero() -> void:
	AudioVolume.apply(0.0)
	assert_true(AudioServer.is_bus_mute(AudioVolume.MASTER_BUS))
	AudioVolume.apply(0.5)
	assert_false(AudioServer.is_bus_mute(AudioVolume.MASTER_BUS))
	assert_almost_eq(AudioServer.get_bus_volume_db(AudioVolume.MASTER_BUS), linear_to_db(0.5), 0.01)
	AudioVolume.apply(1.0)
