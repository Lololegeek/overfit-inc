extends GutTest
## Le casque relié à un ordinateur : lancement, réglages à part, rendu complet.

const PATH: String = "user://test_vr_launch.cfg"


func after_each() -> void:
	VrMode.stop()
	DirAccess.remove_absolute(PATH)


func _on_computer() -> void:
	VrMode.start(get_viewport(), VrComfort.new(), true)


func test_arguments_open_the_headset_or_the_screen() -> void:
	var headset: PackedStringArray = VrLaunch.arguments(true)
	assert_eq(headset.slice(-6), PackedStringArray(["--xr-mode", "on", "--rendering-method", "mobile", "--", "--vr"]))
	assert_false(VrLaunch.arguments(false).has(VrLaunch.FLAG))
	assert_false(VrLaunch.is_requested(), "un lancement ordinaire reste sur l'écran")
	assert_false(ProjectSettings.get_setting("xr/openxr/enabled"), "SteamVR ne s'ouvre pas tout seul")


func test_the_shortcut_uses_the_same_arguments() -> void:
	var text: String = FileAccess.get_file_as_string("res://tools/windows/Overfit Inc VR.bat")
	assert_string_contains(text, "OverfitInc.exe\" --xr-mode on --rendering-method mobile -- --vr")


func test_each_way_of_playing_keeps_its_own_graphics() -> void:
	var store: GraphicsSettingsStore = GraphicsSettingsStore.new(PATH)
	var screen: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.ULTRA)
	store.save(screen)
	_on_computer()
	var headset: GraphicsSettings = store.load_or_default(false)
	assert_eq(headset.shadows, GraphicsSettings.Shadows.SUN_ONLY)
	assert_true(headset.glow)
	assert_eq(headset.msaa, 4)
	headset.msaa = 2
	store.save(headset)
	assert_eq(store.load_or_default(false).msaa, 2)
	VrMode.stop()
	assert_true(store.load_or_default(false).equals(screen), "l'écran n'a pas bougé")


func test_the_quest_keeps_its_light_settings() -> void:
	VrMode.start(get_viewport(), VrComfort.new())
	var settings: GraphicsSettings = GraphicsSettings.for_headset()
	assert_eq(settings.shadows, GraphicsSettings.Shadows.OFF)
	assert_false(settings.glow)
	assert_eq(GraphicsApplier.lod_threshold(settings), GraphicsApplier.VR_LOD)


func test_a_computer_shows_small_things_from_further() -> void:
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	add_child_autofree(box)
	VrDetail.lighten(box.get_parent())
	var quest: float = box.visibility_range_end
	box.visibility_range_end = 0.0
	_on_computer()
	VrDetail.lighten(box.get_parent())
	assert_almost_eq(box.visibility_range_end, quest * VrDetail.TETHERED, 0.01)
	VrDetail.set_driving(box.get_parent(), true)
	assert_almost_eq(box.visibility_range_end, quest * VrDetail.TETHERED, 0.01, "rien ne raccourcit au volant")


func test_without_a_headset_the_game_says_what_to_check() -> void:
	assert_false(VrLaunch.has_headset())
	var screen: VrNoHeadset = VrNoHeadset.new()
	add_child_autofree(screen)
	for button: String in ["RetryButton", "ScreenButton", "QuitButton"]:
		assert_not_null(screen.find_child(button, true, false), button)


func test_the_title_screen_offers_the_headset_on_a_computer() -> void:
	var title: TitleScreen = TitleScreen.new()
	add_child_autofree(title)
	var button: Button = title.find_child("VrButton", true, false) as Button
	assert_eq(button != null, VrLaunch.is_available())
	if button != null:
		assert_string_contains(button.text, "Jouer en VR")


func test_headset_menu_hides_what_the_headset_decides() -> void:
	_on_computer()
	var panel: GraphicsSettingsPanel = GraphicsSettingsPanel.new()
	add_child_autofree(panel)
	for key: String in ["window_mode", "max_fps", "vsync"]:
		assert_false((panel.find_child(key, true, false) as Control).visible, key)
	assert_true((panel.find_child("shadows", true, false) as Control).visible)


func test_every_common_controller_moves_grabs_and_opens_the_menu() -> void:
	var map: OpenXRActionMap = load("res://openxr_action_map.tres") as OpenXRActionMap
	for path: String in ["oculus/touch_controller", "valve/index_controller", "htc/vive_controller",
			"microsoft/motion_controller", "hp/mixed_reality_controller"]:
		var profile: OpenXRInteractionProfile = map.find_interaction_profile("/interaction_profiles/" + path)
		assert_not_null(profile, path)
		if profile == null:
			continue
		for hand: String in ["left", "right"]:
			var known: Dictionary[String, bool] = {}
			for binding: OpenXRIPBinding in profile.bindings:
				if binding.binding_path.contains("/%s/" % hand):
					known[binding.action.resource_name] = true
			for action: String in ["grip_pose", "aim_pose", "trigger", "grip", "primary", "haptic"]:
				assert_true(known.has(action), "%s %s %s" % [path, hand, action])
			assert_true(known.has("menu_button") or known.has("by_button"), "%s %s menu" % [path, hand])
