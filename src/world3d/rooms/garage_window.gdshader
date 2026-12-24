shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Le dehors vu par la fenêtre du garage : le ciel en photo de la rue, dans la
// vraie direction du regard, et les toits du quartier dessinés devant, avec
// leurs fenêtres qui s'allument le soir.

uniform sampler2D day_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D night_sky : source_color, filter_linear_mipmap, repeat_enable;
uniform float day_amount : hint_range(0.0, 1.0) = 1.0;
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
// Maisons par radian de regard, et hauteur (tangente) des toits.
uniform float houses = 6.0;
uniform float roofline = 0.045;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float around = atan(way.x, way.z);
	vec2 uv = vec2(around / TAU + 0.32, acos(clamp(way.y, -1.0, 1.0)) / PI);
	// Le raccord derrière soi ne doit pas tomber au dernier niveau de mipmap.
	vec3 day = textureLod(day_sky, uv, 0.0).rgb * 1.25;
	vec3 dusk = textureLod(dusk_sky, uv, 0.0).rgb * 1.15;
	vec3 night = textureLod(night_sky, uv, 0.0).rgb;
	night = night * night * vec3(0.2, 0.27, 0.5);
	vec3 seen = mix(night, mix(day, dusk, dusk_amount), day_amount);

	float place = around * houses;
	float number = floor(place);
	float across = fract(place);
	float rise = way.y / max(0.001, length(way.xz));
	float gable = (0.5 - abs(across - 0.5)) * (hash(number + 3.0) > 0.45 ? 0.09 : 0.0);
	float top = roofline * (0.35 + 1.3 * hash(number)) + gable;
	if (rise < top) {
		vec3 wall = mix(vec3(0.6, 0.36, 0.27), vec3(0.8, 0.74, 0.62), hash(number + 7.0));
		wall = mix(wall, mix(vec3(0.24, 0.26, 0.31), vec3(0.5, 0.22, 0.15), hash(number + 11.0)), smoothstep(top - gable - 0.016, top - gable - 0.014, rise));
		vec2 cell = vec2(across * 4.0, (rise + 0.6) * 32.0);
		vec2 inside = step(vec2(0.3, 0.3), fract(cell)) * step(fract(cell), vec2(0.7, 0.8));
		float pane = inside.x * inside.y * step(rise, top - gable - 0.022);
		float lamp = step(0.55, hash(number * 13.0 + floor(cell.x) * 3.0 + floor(cell.y) * 7.0));
		vec3 lit = wall * mix(vec3(0.018, 0.024, 0.05), mix(vec3(1.0), vec3(0.62, 0.42, 0.36), dusk_amount), day_amount);
		vec3 glass = mix(mix(vec3(0.01, 0.014, 0.03), vec3(0.95, 0.66, 0.32), lamp), vec3(0.2, 0.25, 0.32), day_amount);
		// Volets, bord du toit et ombre entre deux maisons.
		float shutter = step(0.18, fract(cell.x)) * step(fract(cell.x), 0.82) * inside.y * step(rise, top - gable - 0.022);
		lit *= mix(1.0, 0.62, shutter * step(0.4, hash(number + 5.0)));
		lit *= 0.72 + 0.28 * smoothstep(0.0, 0.05, min(across, 1.0 - across));
		seen = mix(lit, glass, pane);
		// Voile de l'air le jour.
		seen = mix(seen, mix(vec3(0.62, 0.72, 0.85), vec3(0.7, 0.55, 0.5), dusk_amount), 0.16 * day_amount);
	}
	// En bas, une haie puis la pelouse du voisin (qui ne dit jamais bonjour).
	float leaves = hash(floor(around * 220.0) + floor(rise * 160.0) * 17.0);
	float hedge = -0.055 + 0.012 * sin(around * 31.0) + 0.006 * sin(around * 83.0) + 0.006 * leaves;
	if (rise < hedge) {
		float lawn = smoothstep(-0.17, -0.19, rise);
		vec3 green = mix(vec3(0.13, 0.22, 0.09) * (0.65 + 0.5 * leaves), vec3(0.3, 0.42, 0.16) * (0.9 + 0.15 * leaves), lawn);
		green *= mix(1.0, 0.7, smoothstep(-0.1, -0.17, rise) * (1.0 - lawn));
		seen = green * mix(vec3(0.03, 0.045, 0.09), mix(vec3(1.0), vec3(0.75, 0.5, 0.42), dusk_amount), day_amount);
	}
	// Reflet léger de la pièce sur le verre.
	ALBEDO = mix(seen, vec3(0.05, 0.05, 0.06), 0.08);
}
