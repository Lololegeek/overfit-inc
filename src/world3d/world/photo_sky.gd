class_name PhotoSky
extends RefCounted
## Ciel en photo pour la rue : trois panoramas (jour, crépuscule, nuit) fondus
## par un shader de ciel selon l'heure. Remplace le ciel calculé, qui faisait un
## aplat gris-bleu sans nuages.

const SHADER: Shader = preload("res://src/world3d/world/photo_sky.gdshader")
const DAY: String = "res://assets/textures/sky/sky_day.jpg"
const DUSK: String = "res://assets/textures/sky/sky_dusk.jpg"
const NIGHT: String = "res://assets/textures/sky/sky_night.jpg"
## Luminosité du ciel de jour et de nuit (le tonemapping fait le reste).
const DAY_ENERGY: float = 1.5
const NIGHT_ENERGY: float = 0.6
## Le crépuscule prend la main quand le soleil est bas (lumière sous ce seuil).
const DUSK_LIGHT: float = 0.35

var material: ShaderMaterial = ShaderMaterial.new()


## Ciel prêt, ou null si les panoramas manquent (le ciel calculé reste alors).
static func create(ground: Color) -> PhotoSky:
	if not (ResourceLoader.exists(DAY) and ResourceLoader.exists(DUSK) and ResourceLoader.exists(NIGHT)):
		return null
	var sky: PhotoSky = PhotoSky.new()
	sky.material.shader = SHADER
	sky.material.set_shader_parameter("day_sky", load(DAY))
	sky.material.set_shader_parameter("dusk_sky", load(DUSK))
	sky.material.set_shader_parameter("night_sky", load(NIGHT))
	sky.material.set_shader_parameter("energy", DAY_ENERGY)
	sky.material.set_shader_parameter("night_energy", NIGHT_ENERGY)
	sky.material.set_shader_parameter("ground_color", ground)
	return sky


## Fond jour, crépuscule et nuit selon la lumière du soleil (0 à 1).
func apply(light: float) -> void:
	var day: float = clampf(light * 3.0, 0.0, 1.0)
	var dusk: float = 1.0 - clampf(light / DUSK_LIGHT, 0.0, 1.0) if light > 0.0 else 1.0
	material.set_shader_parameter("day_amount", day)
	material.set_shader_parameter("dusk_amount", dusk)


## Part du crépuscule dans le ciel, pour les tests.
func dusk_amount() -> float:
	return float(material.get_shader_parameter("dusk_amount"))


func day_amount() -> float:
	return float(material.get_shader_parameter("day_amount"))
