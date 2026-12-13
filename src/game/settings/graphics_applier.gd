class_name GraphicsApplier
extends RefCounted
## Applique des `GraphicsSettings` au moteur : résolution 3D, anti-crénelage,
## ombres des lumières de la scène, lueur, limite d'images et synchro verticale.

## Les lumières gardent en métadonnée l'ombre voulue dans la scène : couper puis
## rallumer les ombres ne doit pas en ajouter là où il n'y en avait pas.
const DESIGNED_SHADOW_META: StringName = &"designed_shadow"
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


static func apply(settings: GraphicsSettings, viewport: Viewport, scene_root: Node,
		environment: Environment) -> void:
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = settings.render_scale
	viewport.msaa_3d = MSAA_MODES[settings.msaa]
	viewport.positional_shadow_atlas_size = POSITIONAL_ATLAS[settings.shadows]
	RenderingServer.directional_shadow_atlas_set_size(DIRECTIONAL_ATLAS[settings.shadows], true)
	apply_shadows(settings.shadows, scene_root)
	if environment != null:
		environment.glow_enabled = settings.glow
	Engine.max_fps = settings.max_fps
	var window: Window = viewport as Window
	if window != null:
		window.content_scale_factor = settings.ui_scale
	DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if settings.vsync else DisplayServer.VSYNC_DISABLED)


static func apply_shadows(shadows: GraphicsSettings.Shadows, scene_root: Node) -> void:
	for node: Node in scene_root.find_children("*", "Light3D", true, false):
		var light: Light3D = node as Light3D
		if not light.has_meta(DESIGNED_SHADOW_META):
			light.set_meta(DESIGNED_SHADOW_META, light.shadow_enabled)
		var designed: bool = light.get_meta(DESIGNED_SHADOW_META)
		light.shadow_enabled = designed and _allows(shadows, light)


static func _allows(shadows: GraphicsSettings.Shadows, light: Light3D) -> bool:
	match shadows:
		GraphicsSettings.Shadows.ALL:
			return true
		GraphicsSettings.Shadows.SUN_ONLY:
			return light is DirectionalLight3D
	return false
