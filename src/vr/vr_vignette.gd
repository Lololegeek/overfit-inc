class_name VrVignette
extends MeshInstance3D
## Anti-nausée : quand le décor glisse sans que le joueur bouge pour de vrai
## (joystick, voiture), les bords de la vue s'assombrissent. À pied, le voile
## passe devant tout ; en voiture, il reste derrière l'habitacle, qui ne bouge
## pas et sert de repère : seule la rue s'assombrit.

const RADIUS: float = 1.0
## En voiture : plus loin que les portières et le pare-brise.
const CABIN_RADIUS: float = 2.1
const SOFTNESS: float = 13.0
## Demi-angle de la zone claire à pleine force (degrés), par réglage.
const OPENINGS: Array[float] = [90.0, 40.0, 32.0, 24.0]
## Demi-angle au repos : hors du champ du casque.
const REST: float = 62.0
const CLOSE_SPEED: float = 7.0
const OPEN_SPEED: float = 3.0
const SEGMENTS: int = 48
const SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never%s;
uniform float opening = 1.2;
uniform float softness = 0.2;
void fragment() {
	// L'angle avec l'axe de la vue est le même pour les deux yeux.
	float angle = acos(clamp(-normalize(VERTEX).z, -1.0, 1.0));
	ALBEDO = vec3(0.0);
	ALPHA = smoothstep(opening, opening + softness, angle);
}
"""

## Mouvement subi en ce moment, de 0 à 1.
var motion: float = 0.0
var in_car: bool = false
var shield: VrComfort.Shield = VrComfort.Shield.MEDIUM
var _amount: float = 0.0
var _front: ShaderMaterial = _material(", depth_test_disabled")
var _behind: ShaderMaterial = _material("")


func _init() -> void:
	name = "Vignette"
	mesh = _ring()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func amount() -> float:
	return _amount


## Demi-angle de la zone claire en ce moment, en degrés.
func opening() -> float:
	return lerpf(REST, OPENINGS[shield], _amount)


func _process(delta: float) -> void:
	var wanted: float = motion if shield != VrComfort.Shield.OFF else 0.0
	_amount = lerpf(_amount, wanted, 1.0 - exp(-(CLOSE_SPEED if wanted > _amount else OPEN_SPEED) * delta))
	visible = _amount > 0.02
	if not visible:
		return
	var material: ShaderMaterial = _behind if in_car else _front
	material_override = material
	scale = Vector3.ONE * (CABIN_RADIUS if in_car else RADIUS)
	material.set_shader_parameter(&"opening", deg_to_rad(opening()))
	material.set_shader_parameter(&"softness", deg_to_rad(SOFTNESS))


static func _material(extra: String) -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = SHADER % extra
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	material.render_priority = 110
	return material


## Un anneau plutôt qu'une plaque : le centre, toujours clair, ne coûte rien.
static func _ring() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var order: PackedInt32Array = PackedInt32Array()
	var inner: float = tan(deg_to_rad(OPENINGS[-1] - 3.0))
	for i: int in SEGMENTS:
		var way: Vector3 = Vector3.UP.rotated(Vector3.BACK, TAU * float(i) / float(SEGMENTS))
		points.append(way * inner + Vector3.FORWARD)
		points.append(way * 5.0 + Vector3.FORWARD)
		var next: int = (i + 1) % SEGMENTS * 2
		order.append_array([i * 2, i * 2 + 1, next, next, i * 2 + 1, next + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = order
	var ring: ArrayMesh = ArrayMesh.new()
	ring.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return ring
