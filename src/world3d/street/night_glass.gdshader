shader_type spatial;
// Vitres des immeubles : reflet du ciel le jour, lumière derrière une partie
// des fenêtres la nuit. Chaque fenêtre tire au sort, d'après sa place dans le
// monde, si elle est allumée et la teinte de sa lampe : pas de données en plus,
// et la même fenêtre reste allumée d'une nuit à l'autre.

global uniform float night_light;
uniform vec3 glass_color : source_color = vec3(0.09, 0.12, 0.16);
uniform float glow = 2.4;
uniform float lit_share = 0.38;

varying flat vec3 origin;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.27, 0.43));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	vec3 cell = floor(origin * 2.0);
	float lit = step(1.0 - lit_share, hash(cell));
	vec3 lamp = mix(vec3(1.0, 0.7, 0.4), vec3(1.0, 0.9, 0.7), hash(cell + 7.0));
	lamp = mix(lamp, vec3(0.5, 0.65, 1.0), step(0.9, hash(cell + 13.0)));
	ALBEDO = glass_color;
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	EMISSION = lamp * lit * night_light * glow;
}
