class_name NightGlass
extends RefCounted
## Matériau des vitres d'immeubles (night_glass.gdshader) : reflet du ciel le
## jour, fenêtres allumées la nuit (tirées au sort par le shader d'après leur
## place). La nuit est réglée pour toute la scène par le paramètre global
## `night_light` (0 le jour, 1 la nuit). Sert aussi aux vitres des fenêtres
## des modèles (matériaux dont le nom figure dans MODEL_GLASS).

const SHADER: Shader = preload("res://src/world3d/street/night_glass.gdshader")
## Matériaux de vitre des modèles glb remplacés par ces vitres.
const MODEL_GLASS: Array[String] = ["FacadeWindowGlass", "FacadeWindowPane"]
const GLOBAL: StringName = &"night_light"
## Teintes des lampes derrière les fenêtres (chaudes, quelques télés bleues).
const LAMPS: Array[Color] = [
	Color(1.0, 0.78, 0.45), Color(1.0, 0.85, 0.6), Color(1.0, 0.7, 0.4),
	Color(0.95, 0.9, 0.8), Color(0.55, 0.7, 1.0),
]
## Part des fenêtres allumées la nuit.
const LIT_SHARE: float = 0.38

static var _material: ShaderMaterial = null
## Nuit en cours (0 le jour, 1 la nuit), pour ce qui doit s'allumer avec elle.
static var amount: float = 0.0


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
	return _material


## Couleur d'instance d'une vitre : la lampe, et un alpha à 1 si elle est allumée.
static func pane_color(rng: RandomNumberGenerator) -> Color:
	var lamp: Color = LAMPS[rng.randi() % LAMPS.size()]
	lamp.a = 1.0 if rng.randf() < LIT_SHARE else 0.0
	return lamp


## Vrai si ce matériau de modèle est une vitre de fenêtre d'immeuble.
static func is_model_glass(material: Material) -> bool:
	return material != null and MODEL_GLASS.has(material.resource_name)


## Règle la nuit pour toutes les vitres (0 le jour, 1 la nuit).
static func set_night(value: float) -> void:
	amount = clampf(value, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set(GLOBAL, amount)
