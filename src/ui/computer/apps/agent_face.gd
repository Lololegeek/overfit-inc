class_name AgentFace
extends Control
## Tête d'un agent d'AgentOps : un écran-visage arrondi à la couleur de son
## rôle, deux yeux en LED, une antenne qui clignote quand il travaille, et sur
## le menton une barre par niveau d'autonomie. Dessinée, sans image.

var tint: Color = OsStyle.ACCENT
var autonomy: int = 1
var active: bool = true
var label_text: String = ""
var _blink: float = 0.0


static func create(diameter: float = 200.0) -> AgentFace:
	var face: AgentFace = AgentFace.new()
	face.name = "AgentFace"
	face.custom_minimum_size = Vector2(diameter, diameter * (1.12 if diameter >= 120.0 else 1.0))
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face


func show_agent(role_id: StringName, autonomy_level: int, working: bool, caption: String = "") -> void:
	tint = OsAvatar.tint_of(String(role_id))
	autonomy = autonomy_level
	active = working
	label_text = caption
	queue_redraw()


func _process(delta: float) -> void:
	if active and is_visible_in_tree():
		_blink = fmod(_blink + delta, 2.0)
		queue_redraw()


func _draw() -> void:
	var caption_height: float = 26.0 if not label_text.is_empty() else 0.0
	var s: float = minf(size.x, size.y - caption_height)
	var origin: Vector2 = Vector2((size.x - s) * 0.5, 0)
	var head: Rect2 = Rect2(origin + Vector2(s * 0.12, s * 0.22), Vector2(s * 0.76, s * 0.66))
	# Antenne.
	var tip: Vector2 = origin + Vector2(s * 0.5, s * 0.07)
	draw_line(tip, Vector2(tip.x, head.position.y), Color(0.7, 0.72, 0.8), maxf(2.0, s * 0.025))
	var lamp: Color = tint.lightened(0.4) if active and _blink < 1.0 else Color(0.35, 0.35, 0.42)
	if active and _blink < 1.0:
		draw_circle(tip, s * 0.07, Color(lamp, 0.3))
	draw_circle(tip, s * 0.04, lamp)
	# Oreilles.
	for side: float in [-1.0, 1.0]:
		var ear: Vector2 = head.get_center() + Vector2(side * head.size.x * 0.52, 0)
		draw_rect(Rect2(ear - Vector2(s * 0.03, s * 0.08), Vector2(s * 0.06, s * 0.16)), tint.darkened(0.35))
	# Tête : boîtier clair, écran sombre dedans.
	var shell: StyleBoxFlat = StyleBoxFlat.new()
	shell.bg_color = tint.darkened(0.1) if active else tint.darkened(0.55)
	shell.set_corner_radius_all(int(s * 0.16))
	shell.shadow_color = Color(tint, 0.35) if active else Color(0, 0, 0, 0.3)
	shell.shadow_size = int(s * 0.06)
	shell.anti_aliasing = true
	draw_style_box(shell, head)
	var screen_rect: Rect2 = head.grow(-s * 0.06)
	screen_rect.size.y -= s * 0.1
	var screen: StyleBoxFlat = StyleBoxFlat.new()
	screen.bg_color = Color(0.04, 0.04, 0.09)
	screen.set_corner_radius_all(int(s * 0.11))
	screen.anti_aliasing = true
	draw_style_box(screen, screen_rect)
	# Yeux en LED (fermés quand l'agent est en pause).
	var eye_color: Color = tint.lightened(0.55) if active else Color(0.4, 0.4, 0.5)
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = screen_rect.get_center() + Vector2(side * screen_rect.size.x * 0.22, -screen_rect.size.y * 0.08)
		if active:
			draw_circle(eye, s * 0.075, Color(eye_color, 0.25))
			draw_rect(Rect2(eye - Vector2(s * 0.04, s * 0.055), Vector2(s * 0.08, s * 0.11)), eye_color)
		else:
			draw_line(eye - Vector2(s * 0.045, 0), eye + Vector2(s * 0.045, 0), eye_color, maxf(2.0, s * 0.02))
	var mouth: Vector2 = screen_rect.get_center() + Vector2(0, screen_rect.size.y * 0.25)
	draw_line(mouth - Vector2(s * 0.08, 0), mouth + Vector2(s * 0.08, 0), Color(eye_color, 0.8), maxf(2.0, s * 0.018))
	# Menton : une barre par niveau d'autonomie.
	var bars: int = 4
	var bar_width: float = s * 0.07
	var bar_y: float = head.end.y - s * 0.075
	for i: int in bars:
		var x: float = head.get_center().x + (float(i) - float(bars - 1) * 0.5) * bar_width * 1.5 - bar_width * 0.5
		draw_rect(Rect2(x, bar_y, bar_width, s * 0.035), Color(1, 1, 1, 0.85) if i <= autonomy else Color(0, 0, 0, 0.25))
	if not label_text.is_empty():
		var font_size: int = OsStyle.SIZE_BODY
		var width: float = UiKit.FONT_BOLD.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(UiKit.FONT_BOLD, Vector2(size.x * 0.5 - width * 0.5, size.y - 6.0), label_text, HORIZONTAL_ALIGNMENT_LEFT,
				-1, font_size, OsStyle.TEXT)
