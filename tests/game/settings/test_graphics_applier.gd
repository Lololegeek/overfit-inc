extends GutTest
## Application des paramètres graphiques au moteur et aux lumières.

var _root: Node3D
var _sun: DirectionalLight3D
var _lamp: OmniLight3D
var _glow: OmniLight3D


func before_each() -> void:
	_root = Node3D.new()
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_lamp = OmniLight3D.new()
	_lamp.shadow_enabled = true
	_glow = OmniLight3D.new()
	_glow.shadow_enabled = false
	for light: Light3D in [_sun, _lamp, _glow]:
		_root.add_child(light)
	add_child_autofree(_root)


func after_each() -> void:
	Engine.max_fps = 0


func test_shadow_levels_follow_the_setting() -> void:
	GraphicsApplier.apply_shadows(GraphicsSettings.Shadows.SUN_ONLY, _root)
	assert_true(_sun.shadow_enabled)
	assert_false(_lamp.shadow_enabled)
	GraphicsApplier.apply_shadows(GraphicsSettings.Shadows.OFF, _root)
	assert_false(_sun.shadow_enabled)
	GraphicsApplier.apply_shadows(GraphicsSettings.Shadows.ALL, _root)
	assert_true(_sun.shadow_enabled)
	assert_true(_lamp.shadow_enabled)
	assert_false(_glow.shadow_enabled, "Une lumière sans ombre dans la scène n'en gagne pas.")


func test_sun_shadow_is_lighter_outside_the_top_setting() -> void:
	_sun.directional_shadow_max_distance = 80.0
	GraphicsApplier.apply_shadows(GraphicsSettings.Shadows.SUN_ONLY, _root)
	assert_eq(_sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS)
	assert_lte(_sun.directional_shadow_max_distance, GraphicsApplier.LIGHT_SUN_DISTANCE)
	GraphicsApplier.apply_shadows(GraphicsSettings.Shadows.ALL, _root)
	assert_eq(_sun.directional_shadow_mode, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "le réglage haut retrouve l'ombre d'origine")
	assert_eq(_sun.directional_shadow_max_distance, 80.0)


func test_apply_sets_viewport_environment_and_frame_cap() -> void:
	var viewport: SubViewport = SubViewport.new()
	add_child_autofree(viewport)
	var environment: Environment = Environment.new()
	var settings: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW)
	settings.max_fps = 30
	GraphicsApplier.apply(settings, viewport, _root, environment)
	assert_almost_eq(viewport.scaling_3d_scale, settings.render_scale, 0.001)
	assert_eq(viewport.msaa_3d, Viewport.MSAA_DISABLED)
	assert_false(environment.glow_enabled)
	assert_eq(Engine.max_fps, 30)


func test_compatibility_renderer_keeps_advanced_effects_off() -> void:
	var environment: Environment = Environment.new()
	var settings: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.ULTRA)
	GraphicsApplier.apply_environment(settings, environment, false)
	assert_false(environment.ssao_enabled)
	assert_false(environment.volumetric_fog_enabled)
	GraphicsApplier.apply_environment(settings, environment, true)
	assert_true(environment.ssao_enabled)
	assert_true(environment.ssil_enabled)
	assert_true(environment.volumetric_fog_enabled)


func test_distant_models_simplify_sooner_when_the_3d_image_is_smaller() -> void:
	var high: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.HIGH)
	var medium: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.MEDIUM)
	var low: GraphicsSettings = GraphicsSettings.from_preset(GraphicsSettings.Preset.LOW)
	assert_eq(GraphicsApplier.lod_threshold(high), 1.0)
	assert_gt(GraphicsApplier.lod_threshold(medium), GraphicsApplier.lod_threshold(high))
	assert_gt(GraphicsApplier.lod_threshold(low), GraphicsApplier.lod_threshold(medium))
