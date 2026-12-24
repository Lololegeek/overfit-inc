shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le dehors vu par une fenêtre : le ciel en photo de la rue, dans la vraie
// direction du regard, et le paysage dessiné devant (maisons, tours vues d'en
// haut ou montagnes), puis une haie ou de l'eau. Les fenêtres d'en face
// s'allument le soir. Aucun décor à modéliser derrière la vitre.

const int HOUSES = 0;
const int TOWERS = 1;
const int MOUNTAINS = 2;
const int HEDGE = 0;
const int WATER = 1;

uniform sampler2D day_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D night_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform float day_amount : hint_range(0.0, 1.0) = 1.0;
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
uniform int land = 0;
// Premier plan : 0 haie et pelouse, 1 eau, 2 rien.
uniform int foreground = 0;
// Bâtiments par radian de regard, et hauteur (tangente) des toits.
uniform float houses = 6.0;
uniform float roofline = 0.045;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float ridge(float x) {
	float n = floor(x);
	return mix(hash(n), hash(n + 1.0), fract(x));
}

vec3 sky_at(vec3 way) {
	vec2 uv = vec2(atan(way.x, way.z) / TAU + 0.32, acos(clamp(way.y, -1.0, 1.0)) / PI);
	// Le raccord derrière soi ne doit pas tomber au dernier niveau de mipmap.
	vec3 day = textureLod(day_sky, uv, 0.0).rgb * 1.25;
	vec3 dusk = textureLod(dusk_sky, uv, 0.0).rgb * 1.15;
	vec3 night = textureLod(night_sky, uv, 0.0).rgb;
	night = night * night * vec3(0.2, 0.27, 0.5);
	return mix(night, mix(day, dusk, dusk_amount), day_amount);
}

vec3 haze() {
	return mix(vec3(0.62, 0.72, 0.85), vec3(0.7, 0.55, 0.5), dusk_amount);
}

// Une rangée de bâtiments : `top` est la hauteur du toit, `size` leur échelle.
vec3 building(vec3 behind, float place, float rise, float base, float size, float seed) {
	float number = floor(place) + seed;
	float across = fract(place);
	float gable = land == TOWERS ? 0.0 : (0.5 - abs(across - 0.5)) * (hash(number + 3.0) > 0.45 ? 0.09 : 0.0);
	float top = base * (land == TOWERS ? 1.0 : 0.35 + 1.3 * hash(number)) + gable;
	if (land == TOWERS) {
		top += (hash(number) - 0.6) * 0.3 * size;
	}
	if (rise >= top) {
		return behind;
	}
	vec3 wall = mix(vec3(0.6, 0.36, 0.27), vec3(0.8, 0.74, 0.62), hash(number + 7.0));
	if (land == TOWERS) {
		wall = mix(vec3(0.38, 0.44, 0.52), vec3(0.72, 0.7, 0.66), hash(number + 7.0));
	}
	vec3 roof = mix(vec3(0.24, 0.26, 0.31), vec3(0.5, 0.22, 0.15), hash(number + 11.0));
	float eave = top - gable - 0.014;
	wall = mix(wall, land == TOWERS ? wall * 0.6 : roof, smoothstep(eave - 0.002, eave, rise));
	vec2 cell = vec2(across * 4.0, (rise + 2.0) * 32.0 / size);
	vec2 inside = step(vec2(0.3, 0.3), fract(cell)) * step(fract(cell), vec2(0.7, 0.8));
	float under = step(rise, eave - 0.008);
	float pane = inside.x * inside.y * under;
	float lamp = step(0.55, hash(number * 13.0 + floor(cell.x) * 3.0 + floor(cell.y) * 7.0));
	vec3 lit = wall * mix(vec3(0.018, 0.024, 0.05), mix(vec3(1.0), vec3(0.62, 0.42, 0.36), dusk_amount), day_amount);
	vec3 glass = mix(mix(vec3(0.01, 0.014, 0.03), vec3(0.95, 0.66, 0.32), lamp), vec3(0.2, 0.25, 0.32), day_amount);
	// Volets, bord du toit et ombre entre deux bâtiments.
	float shutter = step(0.18, fract(cell.x)) * step(fract(cell.x), 0.82) * inside.y * under;
	lit *= mix(1.0, 0.62, shutter * step(0.4, hash(number + 5.0)) * (land == TOWERS ? 0.0 : 1.0));
	lit *= 0.72 + 0.28 * smoothstep(0.0, 0.05, min(across, 1.0 - across));
	// Voile de l'air le jour.
	return mix(mix(lit, glass, pane), haze(), 0.16 * day_amount);
}

vec3 mountains(vec3 behind, float around, float rise) {
	vec3 seen = behind;
	for (int layer = 0; layer < 2; layer++) {
		float seed = float(layer) * 37.0;
		float top = (layer == 0 ? 0.03 : -0.005)
				+ (layer == 0 ? 1.0 : 0.22) * (0.1 * ridge(around * 4.0 + seed) + 0.045 * ridge(around * 13.0 + seed)
				+ 0.016 * ridge(around * 47.0 + seed));
		if (rise < top) {
			float snow = smoothstep(0.075, 0.1, rise + 0.03 * ridge(around * 90.0)) * (layer == 0 ? 1.0 : 0.0);
			vec3 rock = layer == 0 ? vec3(0.34, 0.4, 0.48) : vec3(0.13, 0.24, 0.16) * (0.8 + 0.4 * ridge(around * 160.0));
			rock = mix(rock, vec3(0.92, 0.95, 1.0), snow);
			rock *= mix(vec3(0.02, 0.03, 0.06), mix(vec3(1.0), vec3(0.9, 0.58, 0.5), dusk_amount), day_amount);
			seen = mix(rock, haze(), (layer == 0 ? 0.3 : 0.1) * day_amount);
		}
	}
	return seen;
}

void fragment() {
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float around = atan(way.x, way.z);
	float rise = way.y / max(0.001, length(way.xz));
	vec3 seen = sky_at(way);
	if (land == MOUNTAINS) {
		seen = mountains(seen, around, rise);
	} else {
		if (land == TOWERS) {
			seen = building(seen, around * houses * 1.7 + 0.37, rise, roofline + 0.05, 0.55, 90.0);
			seen = mix(seen, haze(), 0.25 * day_amount);
		}
		seen = building(seen, around * houses, rise, roofline, 1.0, 0.0);
	}
	if (foreground == HEDGE) {
		// En bas, une haie puis la pelouse du voisin (qui ne dit jamais bonjour).
		float leaves = hash(floor(around * 220.0) + floor(rise * 160.0) * 17.0);
		float hedge = -0.055 + 0.012 * sin(around * 31.0) + 0.006 * sin(around * 83.0) + 0.006 * leaves;
		if (rise < hedge) {
			float lawn = smoothstep(-0.17, -0.19, rise);
			vec3 green = mix(vec3(0.13, 0.22, 0.09) * (0.65 + 0.5 * leaves), vec3(0.3, 0.42, 0.16) * (0.9 + 0.15 * leaves), lawn);
			green *= mix(1.0, 0.7, smoothstep(-0.1, -0.17, rise) * (1.0 - lawn));
			seen = green * mix(vec3(0.03, 0.045, 0.09), mix(vec3(1.0), vec3(0.75, 0.5, 0.42), dusk_amount), day_amount);
		}
	} else if (foreground == WATER && rise < -0.015) {
		// L'eau renvoie le ciel, froissé par des vaguelettes serrées au loin.
		float far = 1.0 / max(0.015, -rise);
		float wave = sin(far * 5.0 + TIME * 1.3 + 3.0 * sin(around * 9.0)) * 0.5
				+ sin(far * 11.0 - TIME * 1.9 + around * 40.0) * 0.5;
		vec3 mirror = sky_at(normalize(vec3(way.x, -way.y + 0.03 * wave + 0.05, way.z)));
		vec3 deep = vec3(0.03, 0.12, 0.15) * mix(0.12, 1.0, day_amount);
		seen = mix(deep, mirror, clamp(0.75 + rise * 1.1, 0.2, 0.75)) * (0.92 + 0.1 * wave);
	}
	// Reflet léger de la pièce sur le verre.
	ALBEDO = mix(seen, vec3(0.05, 0.05, 0.06), 0.08);
}
