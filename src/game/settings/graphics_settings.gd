class_name GraphicsSettings
extends RefCounted
## Paramètres graphiques choisis par le joueur. Données pures : appliquer les
## réglages est le rôle de `GraphicsApplier`, les enregistrer celui de
## `GraphicsSettingsStore`. Toute valeur lue est ramenée à un choix autorisé.

## ULTRA vient après CUSTOM pour garder la valeur des réglages déjà enregistrés.
enum Preset { LOW, MEDIUM, HIGH, CUSTOM, ULTRA }
enum Shadows { OFF, SUN_ONLY, ALL }
## Fenêtre, plein écran sans bordure, plein écran exclusif (ordinateur seulement).
enum WindowMode { WINDOWED, FULLSCREEN, EXCLUSIVE }
## Lissage de l'image après le rendu (s'ajoute au MSAA). TAA : ordinateur seulement.
enum ScreenAA { OFF, FXAA, TAA }

const RENDER_SCALES: Array[float] = [0.5, 0.67, 0.75, 0.85, 1.0]
const MSAA_LEVELS: Array[int] = [0, 2, 4]
const FPS_LIMITS: Array[int] = [30, 60, 0]
## Taille de l'interface (plus grande sur téléphone, pour lire et toucher).
const UI_SCALES: Array[float] = [1.0, 1.25, 1.5, 1.75]
## Volume général des sons (0 : muet). Les préréglages n'y touchent pas.
const VOLUMES: Array[float] = [0.0, 0.25, 0.5, 0.75, 1.0]

var preset: Preset = Preset.HIGH
## Part de la définition de l'écran utilisée pour la 3D (l'interface reste nette).
var render_scale: float = 1.0
## Anti-crénelage MSAA de la 3D : 0, 2 ou 4 échantillons.
var msaa: int = 2
var shadows: Shadows = Shadows.ALL
var glow: bool = true
## Images par seconde maximum, 0 pour illimité.
var max_fps: int = 0
var vsync: bool = true
var ui_scale: float = 1.0
var window_mode: WindowMode = WindowMode.FULLSCREEN
var screen_aa: ScreenAA = ScreenAA.OFF
## Effets du rendu avancé (Forward+, ordinateur) : ignorés en rendu compatible.
var ambient_occlusion: bool = true
var indirect_light: bool = false
var volumetric_fog: bool = false
var volume: float = 1.0


static func from_preset(value: Preset) -> GraphicsSettings:
	var settings: GraphicsSettings = GraphicsSettings.new()
	settings.apply_preset(value)
	return settings


## Réglages de départ : Élevé et plein écran sur ordinateur, Moyen et
## 30 images/s sur téléphone pour ménager la batterie et la chauffe.
static func default_for(is_mobile: bool) -> GraphicsSettings:
	if VrMode.active:
		return for_headset()
	var settings: GraphicsSettings = from_preset(Preset.MEDIUM if is_mobile else Preset.HIGH)
	if is_mobile:
		settings.max_fps = 30
		settings.ui_scale = 1.5
	return settings


## Casque autonome : image nette et lissée, sans ombres ni lueur, qui coûtent
## une passe de plus par œil. Relié à un ordinateur, il a droit au soleil et aux
## écrans qui brillent ; le reste se règle dans le menu.
static func for_headset() -> GraphicsSettings:
	var settings: GraphicsSettings = GraphicsSettings.new()
	settings._set_quality(1.0, 2, Shadows.OFF, false, ScreenAA.OFF, false, false, false)
	if VrMode.tethered:
		settings.msaa = 4
		settings.shadows = Shadows.SUN_ONLY
		settings.glow = true
	settings.preset = Preset.CUSTOM
	settings.vsync = false
	return settings


static func from_dict(values: Dictionary) -> GraphicsSettings:
	var settings: GraphicsSettings = GraphicsSettings.new()
	var preset_value: int = int(values.get("preset", Preset.HIGH))
	settings.preset = (preset_value if Preset.values().has(preset_value) else Preset.CUSTOM) as Preset
	settings.render_scale = _nearest_float(RENDER_SCALES, float(values.get("render_scale", 1.0)))
	settings.msaa = _nearest_int(MSAA_LEVELS, int(values.get("msaa", 2)))
	settings.shadows = clampi(int(values.get("shadows", Shadows.ALL)), Shadows.OFF, Shadows.ALL) as Shadows
	settings.glow = bool(values.get("glow", true))
	var fps: int = int(values.get("max_fps", 0))
	settings.max_fps = fps if FPS_LIMITS.has(fps) else 0
	settings.vsync = bool(values.get("vsync", true))
	settings.ui_scale = _nearest_float(UI_SCALES, float(values.get("ui_scale", 1.0)))
	settings.window_mode = clampi(int(values.get("window_mode", WindowMode.FULLSCREEN)),
			WindowMode.WINDOWED, WindowMode.EXCLUSIVE) as WindowMode
	settings.screen_aa = clampi(int(values.get("screen_aa", ScreenAA.OFF)), ScreenAA.OFF, ScreenAA.TAA) as ScreenAA
	settings.ambient_occlusion = bool(values.get("ambient_occlusion", true))
	settings.indirect_light = bool(values.get("indirect_light", false))
	settings.volumetric_fog = bool(values.get("volumetric_fog", false))
	settings.volume = _nearest_float(VOLUMES, float(values.get("volume", 1.0)))
	return settings


func to_dict() -> Dictionary:
	return {
		"preset": preset,
		"render_scale": render_scale,
		"msaa": msaa,
		"shadows": shadows,
		"glow": glow,
		"max_fps": max_fps,
		"vsync": vsync,
		"ui_scale": ui_scale,
		"window_mode": window_mode,
		"screen_aa": screen_aa,
		"ambient_occlusion": ambient_occlusion,
		"indirect_light": indirect_light,
		"volumetric_fog": volumetric_fog,
		"volume": volume,
	}


## Remplace les réglages par ceux d'un préréglage. Personnalisé ne change rien
## d'autre que le libellé.
func apply_preset(value: Preset) -> void:
	preset = value
	match value:
		Preset.LOW:
			_set_quality(0.67, 0, Shadows.OFF, false, ScreenAA.OFF, false, false, false)
		Preset.MEDIUM:
			_set_quality(0.85, 0, Shadows.SUN_ONLY, true, ScreenAA.FXAA, false, false, false)
		Preset.HIGH:
			_set_quality(1.0, 2, Shadows.ALL, true, ScreenAA.FXAA, true, false, false)
		Preset.ULTRA:
			_set_quality(1.0, 4, Shadows.ALL, true, ScreenAA.TAA, true, true, true)


func _set_quality(scale: float, msaa_level: int, shadow_level: Shadows, glow_on: bool, aa: ScreenAA,
		occlusion: bool, indirect: bool, fog: bool) -> void:
	render_scale = scale
	msaa = msaa_level
	shadows = shadow_level
	glow = glow_on
	screen_aa = aa
	ambient_occlusion = occlusion
	indirect_light = indirect
	volumetric_fog = fog


func duplicate_settings() -> GraphicsSettings:
	return GraphicsSettings.from_dict(to_dict())


func equals(other: GraphicsSettings) -> bool:
	return to_dict() == other.to_dict()


static func _nearest_float(choices: Array[float], value: float) -> float:
	var best: float = choices[0]
	for choice: float in choices:
		if absf(choice - value) < absf(best - value):
			best = choice
	return best


static func _nearest_int(choices: Array[int], value: int) -> int:
	var best: int = choices[0]
	for choice: int in choices:
		if absi(choice - value) < absi(best - value):
			best = choice
	return best
