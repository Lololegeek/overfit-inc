shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
// Halo de lumière d'un lampadaire sur le sol : un disque additif qui ne
// s'allume que la nuit. Aucun calcul de lumière : il marche aussi sur
// téléphone et sur le web.

global uniform float night_light;
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.42);
uniform float strength = 0.42;

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float falloff = pow(clamp(1.0 - d, 0.0, 1.0), 2.2);
	ALBEDO = tint * falloff * strength * night_light;
}
