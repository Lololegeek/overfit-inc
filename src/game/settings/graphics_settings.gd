class_name GraphicsSettings
extends RefCounted
## Paramètres graphiques choisis par le joueur. Données pures : appliquer les
## réglages est le rôle de `GraphicsApplier`, les enregistrer celui de
## `GraphicsSettingsStore`. Toute valeur lue est ramenée à un choix autorisé.

enum Preset { LOW, MEDIUM, HIGH, CUSTOM }
enum Shadows { OFF, SUN_ONLY, ALL }

const RENDER_SCALES: Array[float] = [0.5, 0.67, 0.75, 0.85, 1.0]
const MSAA_LEVELS: Array[int] = [0, 2, 4]
const FPS_LIMITS: Array[int] = [30, 60, 0]
## Taille de l'interface (plus grande sur téléphone, pour lire et toucher).
const UI_SCALES: Array[float] = [1.0, 1.25, 1.5, 1.75]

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


static func from_preset(value: Preset) -> GraphicsSettings:
	var settings: GraphicsSettings = GraphicsSettings.new()
	settings.apply_preset(value)
	return settings


## Réglages de départ : Élevé sur ordinateur, Moyen et 30 images/s sur
## téléphone pour ménager la batterie et la chauffe.
static func default_for(is_mobile: bool) -> GraphicsSettings:
	var settings: GraphicsSettings = from_preset(Preset.MEDIUM if is_mobile else Preset.HIGH)
	if is_mobile:
		settings.max_fps = 30
		settings.ui_scale = 1.5
	return settings


static func from_dict(values: Dictionary) -> GraphicsSettings:
	var settings: GraphicsSettings = GraphicsSettings.new()
	settings.preset = clampi(int(values.get("preset", Preset.HIGH)), Preset.LOW, Preset.CUSTOM) as Preset
	settings.render_scale = _nearest_float(RENDER_SCALES, float(values.get("render_scale", 1.0)))
	settings.msaa = _nearest_int(MSAA_LEVELS, int(values.get("msaa", 2)))
	settings.shadows = clampi(int(values.get("shadows", Shadows.ALL)), Shadows.OFF, Shadows.ALL) as Shadows
	settings.glow = bool(values.get("glow", true))
	var fps: int = int(values.get("max_fps", 0))
	settings.max_fps = fps if FPS_LIMITS.has(fps) else 0
	settings.vsync = bool(values.get("vsync", true))
	settings.ui_scale = _nearest_float(UI_SCALES, float(values.get("ui_scale", 1.0)))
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
	}


## Remplace les réglages par ceux d'un préréglage. Personnalisé ne change rien
## d'autre que le libellé.
func apply_preset(value: Preset) -> void:
	preset = value
	match value:
		Preset.LOW:
			render_scale = 0.67
			msaa = 0
			shadows = Shadows.OFF
			glow = false
		Preset.MEDIUM:
			render_scale = 0.85
			msaa = 0
			shadows = Shadows.SUN_ONLY
			glow = true
		Preset.HIGH:
			render_scale = 1.0
			msaa = 2
			shadows = Shadows.ALL
			glow = true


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
