class_name VrBlackout
extends MeshInstance3D
## Rideau noir devant les yeux : fondus du jeu, téléportation et rotation par
## crans, sans que l'œil voie le décor glisser.

const SECONDS: float = 0.12
const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled, fog_disabled;
uniform float amount = 0.0;
void fragment() { ALBEDO = vec3(0.0); ALPHA = amount; }
"""

## Fondu demandé par le jeu (sommeil, portes), de 0 à 1.
var wanted: float = 0.0
var _blink: float = 0.0
var _material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	name = "Blackout"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(4.0, 4.0)
	mesh = quad
	position.z = -0.3
	var shader: Shader = Shader.new()
	shader.code = SHADER
	_material.shader = shader
	_material.render_priority = 120
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Clignement : noir tout de suite, puis la vue revient.
func blink() -> void:
	_blink = 1.0


func amount() -> float:
	return maxf(wanted, _blink)


func _process(delta: float) -> void:
	_blink = maxf(0.0, _blink - delta / SECONDS)
	visible = amount() > 0.003
	if visible:
		_material.set_shader_parameter(&"amount", amount())
