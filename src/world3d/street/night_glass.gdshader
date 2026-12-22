shader_type spatial;
// Vitres des immeubles : reflet du ciel le jour, lumière chaude derrière
// certaines fenêtres la nuit. La couleur d'instance (MultiMesh) donne la teinte
// de la lampe, son alpha dit si la pièce est allumée.

global uniform float night_light;
uniform vec3 glass_color : source_color = vec3(0.09, 0.12, 0.16);
uniform float glow = 2.4;

void fragment() {
	ALBEDO = glass_color;
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	EMISSION = COLOR.rgb * COLOR.a * night_light * glow;
}
