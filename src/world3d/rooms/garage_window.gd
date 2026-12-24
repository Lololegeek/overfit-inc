class_name GarageWindow
extends Node3D
## La fenêtre du garage : ce qu'on voit dehors, et la clarté du ciel qui entre
## avec le jour. Sans elle, 10 h et 22 h se ressemblaient.

const SHADER: Shader = preload("res://src/world3d/rooms/garage_window.gdshader")
const SKY: String = "res://assets/textures/sky/sky_%s.jpg"
const CENTER: Vector3 = Vector3(-1.0, 1.55, 3.6)
const SIZE: Vector2 = Vector2(1.3, 0.98)
const DAY_COLOR: Color = Color(0.78, 0.88, 1.0)
const DUSK_COLOR: Color = Color(1.0, 0.66, 0.46)
const LIGHT_ENERGY: float = 5.0
const LIGHT_RANGE: float = 7.5

var _material: ShaderMaterial = ShaderMaterial.new()
var _light: SpotLight3D = SpotLight3D.new()


func _init() -> void:
	name = "Window"
	position = CENTER


func _ready() -> void:
	_material.shader = SHADER
	for moment: String in ["day", "dusk", "night"]:
		if ResourceLoader.exists(SKY % moment):
			_material.set_shader_parameter(moment + "_sky", load(SKY % moment))
	var view: MeshInstance3D = MeshInstance3D.new()
	view.name = "View"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SIZE
	view.mesh = quad
	view.rotation.y = PI
	view.material_override = _material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	_light.name = "SkyLight"
	_light.position.z = -0.1
	_light.rotation_degrees.x = -12.0
	_light.spot_angle = 74.0
	_light.spot_angle_attenuation = 0.6
	_light.spot_range = LIGHT_RANGE
	_light.spot_attenuation = 0.9
	add_child(_light)
	apply_hour(12.0)


func apply_hour(hour: float) -> void:
	var light: float = DaylightCycle.intensity_at(hour)
	var day: float = clampf(light * 3.0, 0.0, 1.0)
	var dusk: float = 1.0 - clampf(light / PhotoSky.DUSK_LIGHT, 0.0, 1.0)
	_material.set_shader_parameter("day_amount", day)
	_material.set_shader_parameter("dusk_amount", dusk)
	_light.visible = light > 0.0
	_light.light_energy = LIGHT_ENERGY * sqrt(light)
	_light.light_color = DAY_COLOR.lerp(DUSK_COLOR, dusk)


func brightness() -> float:
	return _light.light_energy if _light.visible else 0.0
