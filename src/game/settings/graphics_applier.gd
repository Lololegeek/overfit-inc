class_name GraphicsApplier
extends RefCounted
## Applique des `GraphicsSettings` au moteur : fenêtre, résolution 3D,
## anti-crénelage, ombres des lumières de la scène, lueur, occlusion ambiante,
## éclairage indirect, brouillard volumétrique, limite d'images et synchro.
## Les effets avancés n'existent qu'en rendu Forward+ (ordinateur) : en rendu
## compatible (téléphone, web), ils sont simplement laissés éteints.

## Les lumières gardent en métadonnée l'ombre voulue dans la scène : couper puis
## rallumer les ombres ne doit pas en ajouter là où il n'y en avait pas.
const DESIGNED_SHADOW_META: StringName = &"designed_shadow"
const DESIGNED_SUN_META: StringName = &"designed_sun_shadow"
## Ombres « soleil seul » (réglage moyen, téléphones) : moins de tranches et
## une portée plus courte, sinon chaque objet est redessiné jusqu'à quatre fois.
const LIGHT_SUN_DISTANCE: float = 30.0
## Casque autonome : deux yeux à dessiner 72 fois par seconde.
const VR_LOD: float = 3.0
## Casque relié à un ordinateur : la même finesse que sur l'écran, à peu près.
const TETHERED_LOD: float = 1.5
const FORWARD_PLUS: String = "forward_plus"
const DIRECTIONAL_ATLAS: Dictionary[GraphicsSettings.Shadows, int] = {
	GraphicsSettings.Shadows.OFF: 1024,
	GraphicsSettings.Shadows.SUN_ONLY: 2048,
	GraphicsSettings.Shadows.ALL: 4096,
}
const POSITIONAL_ATLAS: Dictionary[GraphicsSettings.Shadows, int] = {
	GraphicsSettings.Shadows.OFF: 0,
	GraphicsSettings.Shadows.SUN_ONLY: 0,
	GraphicsSettings.Shadows.ALL: 2048,
}
const MSAA_MODES: Dictionary[int, Viewport.MSAA] = {
	0: Viewport.MSAA_DISABLED,
	2: Viewport.MSAA_2X,
	4: Viewport.MSAA_4X,
}
const WINDOW_MODES: Dictionary[GraphicsSettings.WindowMode, DisplayServer.WindowMode] = {
	GraphicsSettings.WindowMode.WINDOWED: DisplayServer.WINDOW_MODE_MAXIMIZED,
	GraphicsSettings.WindowMode.FULLSCREEN: DisplayServer.WINDOW_MODE_FULLSCREEN,
	GraphicsSettings.WindowMode.EXCLUSIVE: DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
}
## Densité du brouillard volumétrique : un voile léger, pas une purée de pois.
const VOLUMETRIC_DENSITY: float = 0.012


static func is_forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == FORWARD_PLUS


## Vrai si la plateforme gère le mode de fenêtre (ordinateur avec une vraie fenêtre).
static func controls_window() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web") and DisplayServer.get_name() != "headless"


## Vrai si le rendu sait lisser l'image (FXAA) : pas en Compatibilité (web).
static func supports_screen_aa() -> bool:
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


static func apply(settings: GraphicsSettings, viewport: Viewport, scene_root: Node,
		environment: Environment) -> void:
	var advanced: bool = is_forward_plus()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = settings.render_scale
	viewport.msaa_3d = MSAA_MODES[settings.msaa]
	viewport.mesh_lod_threshold = lod_threshold(settings)
	if supports_screen_aa():
		viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA \
				if settings.screen_aa == GraphicsSettings.ScreenAA.FXAA else Viewport.SCREEN_SPACE_AA_DISABLED
	# Le TAA traîne derrière les mouvements de tête : jamais dans un casque.
	viewport.use_taa = advanced and not VrMode.active and settings.screen_aa == GraphicsSettings.ScreenAA.TAA
	viewport.positional_shadow_atlas_size = POSITIONAL_ATLAS[settings.shadows]
	RenderingServer.directional_shadow_atlas_set_size(DIRECTIONAL_ATLAS[settings.shadows], true)
	var soft: RenderingServer.ShadowQuality = RenderingServer.SHADOW_QUALITY_SOFT_HIGH \
			if settings.shadows == GraphicsSettings.Shadows.ALL else RenderingServer.SHADOW_QUALITY_SOFT_LOW
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	apply_shadows(settings.shadows, scene_root)
	if environment != null:
		apply_environment(settings, environment, advanced)
	# Le casque impose son rythme : le limiter ferait saccader la vue.
	Engine.max_fps = settings.max_fps if not VrMode.active else 0
	AudioVolume.apply(settings.volume)
	var window: Window = viewport as Window
	if window != null:
		window.content_scale_factor = settings.ui_scale
	DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if settings.vsync and not VrMode.active else DisplayServer.VSYNC_DISABLED)
	if window != null and controls_window():
		# Dans un casque, la fenêtre ne montre qu'une copie de la vue.
		apply_window_mode(settings.window_mode if not VrMode.active else GraphicsSettings.WindowMode.WINDOWED)


## Taille (en pixels) d'un détail qu'on accepte de perdre en simplifiant un
## modèle lointain : plus large quand l'image 3D est déjà réduite (téléphone).
## Mesure rue ouest, Moyen : 1,40 → 1,27 million de triangles à 2 px.
static func lod_threshold(settings: GraphicsSettings) -> float:
	if VrMode.active:
		return TETHERED_LOD if VrMode.tethered else VR_LOD
	if settings.render_scale >= 1.0:
		return 1.0
	return 2.0 if settings.render_scale >= 0.75 else 4.0


static func apply_environment(settings: GraphicsSettings, environment: Environment, advanced: bool) -> void:
	environment.glow_enabled = settings.glow
	environment.ssao_enabled = advanced and settings.ambient_occlusion
	environment.ssao_radius = 1.2
	environment.ssao_intensity = 1.6
	environment.ssil_enabled = advanced and settings.indirect_light
	environment.volumetric_fog_enabled = advanced and settings.volumetric_fog
	environment.volumetric_fog_density = VOLUMETRIC_DENSITY
	environment.volumetric_fog_length = 48.0


static func apply_window_mode(mode: GraphicsSettings.WindowMode) -> void:
	var wanted: DisplayServer.WindowMode = WINDOW_MODES[mode]
	if DisplayServer.window_get_mode() != wanted:
		DisplayServer.window_set_mode(wanted)


static func apply_shadows(shadows: GraphicsSettings.Shadows, scene_root: Node) -> void:
	for node: Node in scene_root.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		if not light.has_meta(DESIGNED_SHADOW_META):
			light.set_meta(DESIGNED_SHADOW_META, light.shadow_enabled)
		var designed: bool = light.get_meta(DESIGNED_SHADOW_META)
		light.shadow_enabled = designed and _allows(shadows, light)
		if light is DirectionalLight3D:
			_shape_sun(light as DirectionalLight3D, shadows)


## Allège l'ombre du soleil hors du réglage le plus haut, et la remet sinon.
static func _shape_sun(sun: DirectionalLight3D, shadows: GraphicsSettings.Shadows) -> void:
	if not sun.has_meta(DESIGNED_SUN_META):
		sun.set_meta(DESIGNED_SUN_META, [sun.directional_shadow_mode, sun.directional_shadow_max_distance])
	var designed: Array = sun.get_meta(DESIGNED_SUN_META)
	if shadows == GraphicsSettings.Shadows.ALL:
		sun.directional_shadow_mode = designed[0]
		sun.directional_shadow_max_distance = designed[1]
		return
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = minf(float(designed[1]), LIGHT_SUN_DISTANCE)


static func _allows(shadows: GraphicsSettings.Shadows, light: Light3D) -> bool:
	match shadows:
		GraphicsSettings.Shadows.ALL:
			return true
		GraphicsSettings.Shadows.SUN_ONLY:
			return light is DirectionalLight3D
	return false
