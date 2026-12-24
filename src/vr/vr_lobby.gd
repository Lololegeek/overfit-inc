class_name VrLobby
extends Node3D
## Le décor derrière l'écran titre : un plateau quadrillé dans la nuit violette
## de la marque, le temps de choisir sa partie et de charger le garage.

const FLOOR_SHADER: String = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 cell = abs(fract(world.xz) - 0.5);
	vec2 width = fwidth(world.xz) * 1.2 + 0.004;
	vec2 line = smoothstep(0.5 - width, vec2(0.5), cell);
	float far = clamp(1.0 - length(world.xz) / 14.0, 0.0, 1.0);
	vec3 night = vec3(0.035, 0.03, 0.08);
	ALBEDO = mix(night, vec3(0.42, 0.3, 0.95), max(line.x, line.y) * far * far * 0.8);
}
"""


func _init() -> void:
	name = "Lobby"
	var world: WorldEnvironment = WorldEnvironment.new()
	var night: Environment = Environment.new()
	night.background_mode = Environment.BG_COLOR
	night.background_color = Color(0.035, 0.03, 0.08)
	night.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	night.ambient_light_color = Color(0.65, 0.6, 0.9)
	night.ambient_light_energy = 0.8
	world.environment = night
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 0.7
	add_child(sun)
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	var shader: Shader = Shader.new()
	shader.code = FLOOR_SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	ground.material_override = material
	add_child(ground)
