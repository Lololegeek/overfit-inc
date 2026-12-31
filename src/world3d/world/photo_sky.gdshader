shader_type sky;
// Ciel photographié (Poly Haven, CC0) : panoramas de jour, de crépuscule et de
// nuit fondus selon l'heure. Sous l'horizon, le sol prend le relais.

uniform sampler2D day_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D night_sky : source_color, filter_linear_mipmap, repeat_enable;
// 0 la nuit, 1 en plein jour.
uniform float day_amount : hint_range(0.0, 1.0) = 1.0;
// Part du ciel de crépuscule dans le ciel éclairé.
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
uniform float energy = 1.0;
uniform float night_energy = 0.6;
// Teinte bleutée de la nuit : le panorama est clair, la rue ne l'est pas.
uniform vec3 night_tint = vec3(0.45, 0.58, 1.0);
// Décalage horizontal des panoramas (tour complet = 1).
uniform float turn = 0.0;
uniform vec3 ground_color : source_color = vec3(0.18, 0.2, 0.17);

// Lecture sans couture : là où le tour se referme, la dérivée saute d'un tour
// entier et le ciel était lu dans sa plus petite version (un trait pointillé).
vec3 seamless(sampler2D panorama, vec2 uv, vec2 dx, vec2 dy) {
	return textureGrad(panorama, uv, dx, dy).rgb;
}

void sky() {
	vec2 uv = SKY_COORDS + vec2(turn, 0.0);
	vec2 dx = dFdx(SKY_COORDS);
	vec2 dy = dFdy(SKY_COORDS);
	dx.x -= round(dx.x);
	dy.x -= round(dy.x);
	vec3 day = seamless(day_sky, uv, dx, dy);
	vec3 dusk = seamless(dusk_sky, uv, dx, dy);
	vec3 night = seamless(night_sky, uv, dx, dy);
	night = night * night * night_tint * night_energy;
	vec3 lit = mix(day, dusk, dusk_amount) * energy;
	vec3 color = mix(night, lit, day_amount);
	float below = smoothstep(0.0, -0.06, EYEDIR.y);
	color = mix(color, ground_color * mix(0.12, 1.0, day_amount), below);
	COLOR = color;
}
