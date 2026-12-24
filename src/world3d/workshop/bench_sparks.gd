class_name BenchSparks
extends Node3D
## Étincelles et petit panache quand un essai tourne mal.

const SPARKS: int = 26

var _sparks: CPUParticles3D = CPUParticles3D.new()
var _flash: OmniLight3D = OmniLight3D.new()


func _init() -> void:
	name = "Sparks"
	top_level = true


func _ready() -> void:
	var dot: SphereMesh = SphereMesh.new()
	dot.radius = 0.0022
	dot.height = 0.0044
	dot.radial_segments = 6
	dot.rings = 3
	var hot: StandardMaterial3D = StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.75, 0.3)
	dot.material = hot
	_sparks.mesh = dot
	_sparks.amount = SPARKS
	_sparks.lifetime = 0.7
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.direction = Vector3.UP
	_sparks.spread = 60.0
	_sparks.initial_velocity_min = 0.6
	_sparks.initial_velocity_max = 1.7
	_sparks.gravity = Vector3(0, -4.5, 0)
	_sparks.emitting = false
	add_child(_sparks)
	_flash.light_color = Color(0.7, 0.85, 1.0)
	_flash.light_energy = 0.0
	_flash.omni_range = 1.4
	add_child(_flash)


func burst(at: Vector3) -> void:
	global_position = at
	_sparks.restart()
	_sparks.emitting = true
	var tween: Tween = create_tween()
	for energy: float in [3.0, 0.2, 2.2, 0.0]:
		tween.tween_property(_flash, "light_energy", energy, 0.06)
