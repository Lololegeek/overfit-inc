shader_type spatial;
// Vitres du Gratte-Cloud : reflet sombre le jour, lumière teintée à la couleur
// de l'étage la nuit (couleur d'instance). Chaque vitre tire son intensité au
// sort d'après sa place : la tour vit, sans donnée ni calcul en plus.

global uniform float night_light;
uniform vec3 glass_color : source_color = vec3(0.1, 0.15, 0.2);
uniform float day_glow = 0.42;
uniform float night_glow = 1.7;

varying flat vec3 origin;
varying flat vec3 lamp;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.27, 0.43));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	lamp = COLOR.rgb;
}

void fragment() {
	float power = 0.35 + 0.65 * hash(floor(origin * 2.0));
	float dark = step(0.16, hash(floor(origin * 2.0) + 5.0));
	ALBEDO = mix(glass_color, lamp * 0.7, 0.45);
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	EMISSION = lamp * power * dark * mix(day_glow, night_glow, night_light);
}
