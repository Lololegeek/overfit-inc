class_name PrologueMarker
extends Node3D
## Flèche lumineuse qui flotte au-dessus de ce qu'il faut regarder ou utiliser
## pendant le prologue (tableau, PC, porte, lit). Elle monte et descend
## doucement en tournant sur elle-même.

const BOB_HEIGHT: float = 0.07
const BOB_SPEED: float = 2.6
const SPIN_SPEED: float = 1.4
const COLOR: Color = Color(0.2, 0.9, 1.0)

var _arrow: MeshInstance3D
var _anchor: Vector3 = Vector3.ZERO
var _time: float = 0.0


func _init() -> void:
	name = "PrologueMarker"
	visible = false
	_arrow = MeshInstance3D.new()
	_arrow.name = "Arrow"
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.11
	cone.bottom_radius = 0.0
	cone.height = 0.24
	cone.radial_segments = 4
	cone.rings = 1
	_arrow.mesh = cone
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = COLOR
	glow.emission_enabled = true
	glow.emission = COLOR
	glow.emission_energy_multiplier = 2.0
	glow.no_depth_test = true
	glow.render_priority = 10
	_arrow.material_override = glow
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow)
	var shaft: MeshInstance3D = MeshInstance3D.new()
	shaft.name = "Shaft"
	var stick: CylinderMesh = CylinderMesh.new()
	stick.top_radius = 0.035
	stick.bottom_radius = 0.035
	stick.height = 0.2
	stick.radial_segments = 6
	stick.rings = 1
	shaft.mesh = stick
	shaft.position = Vector3(0.0, 0.21, 0.0)
	shaft.material_override = glow
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arrow.add_child(shaft)


## Pose la flèche, pointe en bas, juste au-dessus de `point` (repère global).
func point_at(point: Vector3) -> void:
	_anchor = point
	global_position = point
	visible = true


func hide_marker() -> void:
	visible = false


func anchor() -> Vector3:
	return _anchor


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_arrow.position.y = sin(_time * BOB_SPEED) * BOB_HEIGHT
	_arrow.rotation.y = _time * SPIN_SPEED
