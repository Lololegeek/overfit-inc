class_name AssistantAvatar
extends Control
## Visage de l'assistant que l'on crée dans Persona : une bulle ronde à la
## couleur de son caractère, des yeux et une bouche qui changent avec lui, et
## autour, une petite pastille par talent. Dessiné, sans image.

## Couleur et humeur de chaque caractère (repli : lavande, sourire).
const LOOKS: Dictionary = {
	&"majordome": [Color(0.55, 0.62, 0.95), &"calm"],
	&"pote": [Color(1.0, 0.62, 0.3), &"grin"],
	&"coach": [Color(0.4, 0.85, 0.55), &"wink"],
	&"compagnon": [Color(0.98, 0.45, 0.68), &"love"],
	&"stagiaire": [Color(0.95, 0.8, 0.35), &"oops"],
}

var persona_id: StringName = &""
var skills: int = 0
var assistant_name: String = ""


static func create() -> AssistantAvatar:
	var avatar: AssistantAvatar = AssistantAvatar.new()
	avatar.name = "Avatar"
	avatar.custom_minimum_size = Vector2(240, 250)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return avatar


func show_persona(id: StringName, skill_count: int, label_text: String) -> void:
	persona_id = id
	skills = skill_count
	assistant_name = label_text
	queue_redraw()


func _draw() -> void:
	var look: Array = LOOKS.get(persona_id, [OsStyle.ACCENT, &"calm"])
	var color: Color = look[0]
	var mood: StringName = look[1]
	var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.42)
	var r: float = minf(size.x, size.y) * 0.3
	for ring: int in 5:
		draw_circle(center, r * (1.55 - ring * 0.1), Color(color, 0.05))
	for i: int in skills:
		var angle: float = -PI * 0.5 + (i - (skills - 1) * 0.5) * 0.55
		var at: Vector2 = center + Vector2(cos(angle), sin(angle)) * r * 1.32
		draw_circle(at, r * 0.13, color.lightened(0.35))
		draw_circle(at, r * 0.07, Color(1, 1, 1, 0.9))
	draw_circle(center + Vector2(0, r * 0.08), r * 1.02, Color(0, 0, 0, 0.3))
	draw_circle(center, r, color)
	draw_circle(center + Vector2(-r * 0.25, -r * 0.3), r * 0.55, Color(1, 1, 1, 0.12))
	var eye_y: float = center.y - r * 0.12
	var ink: Color = Color(0.08, 0.06, 0.16)
	match mood:
		&"love":
			for side: float in [-1.0, 1.0]:
				_heart(Vector2(center.x + side * r * 0.36, eye_y), r * 0.16, ink)
		&"wink":
			draw_circle(Vector2(center.x - r * 0.36, eye_y), r * 0.12, ink)
			draw_line(Vector2(center.x + r * 0.24, eye_y), Vector2(center.x + r * 0.48, eye_y), ink, r * 0.07, true)
		&"oops":
			for side: float in [-1.0, 1.0]:
				draw_circle(Vector2(center.x + side * r * 0.36, eye_y), r * 0.16, Color.WHITE)
				draw_circle(Vector2(center.x + side * r * 0.36 + r * 0.04, eye_y + r * 0.03), r * 0.08, ink)
		_:
			for side: float in [-1.0, 1.0]:
				draw_circle(Vector2(center.x + side * r * 0.36, eye_y), r * 0.12, ink)
				draw_circle(Vector2(center.x + side * r * 0.36 + r * 0.04, eye_y - r * 0.04), r * 0.04, Color.WHITE)
	var mouth_y: float = center.y + r * 0.3
	match mood:
		&"calm":
			draw_line(Vector2(center.x - r * 0.18, mouth_y), Vector2(center.x + r * 0.18, mouth_y), ink, r * 0.07, true)
		&"oops":
			draw_circle(Vector2(center.x, mouth_y + r * 0.02), r * 0.09, ink)
		_:
			draw_arc(Vector2(center.x, mouth_y - r * 0.12), r * 0.28, 0.35, PI - 0.35, 16, ink, r * 0.08, true)
	draw_circle(Vector2(center.x - r * 0.62, center.y + r * 0.12), r * 0.11, Color(1, 0.4, 0.5, 0.35))
	draw_circle(Vector2(center.x + r * 0.62, center.y + r * 0.12), r * 0.11, Color(1, 0.4, 0.5, 0.35))
	var font: Font = UiKit.FONT_BLACK
	var text_size: int = 22
	var width: float = font.get_string_size(assistant_name, HORIZONTAL_ALIGNMENT_CENTER, -1, text_size).x
	draw_string(font, Vector2(center.x - width * 0.5, size.y - 14), assistant_name, HORIZONTAL_ALIGNMENT_LEFT, -1,
			text_size, OsStyle.TEXT)


func _heart(at: Vector2, s: float, color: Color) -> void:
	draw_circle(at + Vector2(-s * 0.45, -s * 0.2), s * 0.5, color)
	draw_circle(at + Vector2(s * 0.45, -s * 0.2), s * 0.5, color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-s * 0.92, -s * 0.05), at + Vector2(s * 0.92, -s * 0.05),
			at + Vector2(0, s * 0.85)]), color)
