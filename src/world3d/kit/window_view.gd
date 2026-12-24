class_name WindowView
extends RefCounted
## Ce qu'on voit par les fenêtres des intérieurs, selon le lieu et l'heure. Un
## matériau par paysage, partagé par toutes les fenêtres qui y donnent.

const SHADER: Shader = preload("res://src/world3d/kit/window_view.gdshader")
const SKY: String = "res://assets/textures/sky/sky_%s.jpg"
const MOMENTS: Array[String] = ["day", "dusk", "night"]
## Pas de fenêtre du tout (le bunker).
const NONE: StringName = &"none"
const DEFAULT: StringName = &"garden"

## Paysage → réglages du shader (voir window_view.gdshader).
const VIEWS: Dictionary[StringName, Dictionary] = {
	&"garden": {"land": 0, "foreground": 0},
	&"canal": {"land": 0, "foreground": 1, "roofline": 0.07},
	&"skyline": {"land": 1, "foreground": 2, "houses": 7.0, "roofline": -0.04},
	&"lake": {"land": 2, "foreground": 1},
}

static var _materials: Dictionary[StringName, ShaderMaterial] = {}
static var _hour: float = 12.0


static func has(view: StringName) -> bool:
	return view == NONE or VIEWS.has(view)


static func material(view: StringName) -> ShaderMaterial:
	if _materials.has(view):
		return _materials[view]
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	for moment: String in MOMENTS:
		if ResourceLoader.exists(SKY % moment):
			mat.set_shader_parameter(moment + "_sky", load(SKY % moment))
	var settings: Dictionary = VIEWS.get(view, {})
	for setting: String in settings:
		mat.set_shader_parameter(setting, settings[setting])
	_materials[view] = mat
	_light(mat)
	return mat


## Fait passer toutes les vues à cette heure du jour.
static func apply_hour(hour: float) -> void:
	_hour = hour
	for view: StringName in _materials:
		_light(_materials[view])


## Part du plein jour (0 la nuit) et part du crépuscule à cette heure.
static func moment(hour: float) -> Vector2:
	var light: float = DaylightCycle.intensity_at(hour)
	return Vector2(clampf(light * 3.0, 0.0, 1.0), 1.0 - clampf(light / PhotoSky.DUSK_LIGHT, 0.0, 1.0))


static func _light(mat: ShaderMaterial) -> void:
	var now: Vector2 = moment(_hour)
	mat.set_shader_parameter("day_amount", now.x)
	mat.set_shader_parameter("dusk_amount", now.y)
