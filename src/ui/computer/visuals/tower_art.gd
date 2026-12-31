class_name TowerArt
extends Control
## Le Gratte-Cloud en coupe, dans la fenêtre de l'appli : les étages finis à
## leur couleur, fenêtres allumées, le chantier sous sa grue, et les étages à
## venir en pointillés. On clique un étage pour voir ce qu'on peut y mettre.

signal floor_picked(index: int)

const GROUND: float = 26.0
const SKY: float = 74.0
const GAP: float = 4.0
const LIT: Color = Color(1.0, 0.88, 0.55)
const STEEL: Color = Color(0.98, 0.72, 0.2)

var _settings: TowerSettings
var _tower: Tower
var _selected: int = 0
var _hover: int = -1
var _time: float = 0.0


static func create(settings: TowerSettings, tower: Tower, selected: int) -> TowerArt:
	var art: TowerArt = TowerArt.new()
	art.name = "TowerArt"
	art.custom_minimum_size = Vector2(250, 470)
	art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	art.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	art._settings = settings
	art._tower = tower
	art._selected = selected
	return art


## Rectangle dessiné d'un étage (0 : rez-de-chaussée, en bas).
func floor_rect(index: int) -> Rect2:
	var step: float = (size.y - GROUND - SKY) / float(_settings.size())
	var width: float = (size.x - 56.0) * (1.0 - 0.045 * index)
	return Rect2(Vector2((size.x - width) * 0.5, size.y - GROUND - step * (index + 1) + GAP), Vector2(width, step - GAP))


func floor_at(point: Vector2) -> int:
	for index: int in _settings.size():
		if floor_rect(index).grow(GAP * 0.5).has_point(point):
			return index
	return -1


func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and floor_at(motion.position) != _hover:
		_hover = floor_at(motion.position)
		queue_redraw()
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and floor_at(click.position) >= 0:
		accept_event()
		floor_picked.emit(floor_at(click.position))


func _process(delta: float) -> void:
	if _tower.is_building() and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	_sky()
	for index: int in _settings.size():
		_floor(index)
	if _tower.is_building():
		_crane(floor_rect(_tower.site_floor))


func _sky() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.07, 0.16)
	box.set_corner_radius_all(16)
	box.border_color = Color(1, 1, 1, 0.08)
	box.set_border_width_all(1)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	for star: int in 26:
		var at: Vector2 = Vector2(fmod(star * 73.7, size.x - 20.0) + 10.0, fmod(star * 41.3, size.y * 0.75) + 10.0)
		draw_circle(at, 1.0 + fmod(star * 0.37, 0.8), Color(1, 1, 1, 0.12 + fmod(star * 0.13, 0.25)))
	draw_rect(Rect2(Vector2(10, size.y - GROUND), Vector2(size.x - 20, 4)), Color(0.35, 0.36, 0.42))


func _floor(index: int) -> void:
	var rect: Rect2 = floor_rect(index)
	var option: TowerOptionDef = _settings.floors[index].find(_tower.floors[index]) if index < _tower.height() else null
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(5)
	box.set_border_width_all(2)
	if _tower.site_floor == index:
		box.bg_color = Color(STEEL, 0.14)
		box.border_color = Color(STEEL, 0.8)
	elif option != null:
		box.bg_color = option.color.darkened(0.45)
		box.border_color = option.color
	else:
		box.bg_color = Color(1, 1, 1, 0.03)
		box.border_color = Color(1, 1, 1, 0.12)
	if index == _selected or index == _hover:
		box.shadow_color = Color(OsStyle.ACCENT, 0.7 if index == _selected else 0.35)
		box.shadow_size = 8
	draw_style_box(box, rect)
	if _tower.site_floor == index:
		_girders(rect)
	elif option != null:
		_windows(rect, option.color, index)
	else:
		_caption(rect, _settings.floors[index].title, Color(1, 1, 1, 0.38))
	if index == _selected:
		var tip: Vector2 = Vector2(rect.position.x - 6.0, rect.get_center().y)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-9, -6), tip + Vector2(-9, 6)]), OsStyle.ACCENT)


func _windows(rect: Rect2, color: Color, index: int) -> void:
	var count: int = 9
	var step: float = (rect.size.x - 16.0) / count
	for column: int in count:
		var lit: bool = (column * 7 + index * 5) % 4 != 0
		draw_rect(Rect2(rect.position + Vector2(8.0 + column * step + 2.0, rect.size.y * 0.26), Vector2(step - 5.0, rect.size.y * 0.48)),
				LIT.lerp(color, 0.25) if lit else color.darkened(0.7))


func _girders(rect: Rect2) -> void:
	var count: int = 6
	var step: float = rect.size.x / count
	for bay: int in count:
		var left: float = rect.position.x + bay * step
		draw_line(Vector2(left, rect.end.y - 2.0), Vector2(left + step, rect.position.y + 2.0), Color(STEEL, 0.55), 2.0, true)
		draw_line(Vector2(left, rect.position.y + 2.0), Vector2(left, rect.end.y - 2.0), Color(STEEL, 0.55), 2.0, true)


## Grue posée sur l'étage en chantier, crochet qui balance.
func _crane(rect: Rect2) -> void:
	var foot: Vector2 = Vector2(rect.get_center().x + rect.size.x * 0.22, rect.position.y)
	var top: Vector2 = foot - Vector2(0, 48)
	var reach: float = 78.0
	draw_line(foot, top, STEEL, 4.0, true)
	draw_line(top + Vector2(28, 0), top - Vector2(reach, 0), STEEL, 4.0, true)
	draw_line(top - Vector2(0, 12), top - Vector2(reach, 0), Color(STEEL, 0.6), 1.5, true)
	draw_line(top - Vector2(0, 12), top + Vector2(28, 0), Color(STEEL, 0.6), 1.5, true)
	draw_rect(Rect2(top + Vector2(18, 0), Vector2(12, 10)), Color(0.5, 0.5, 0.55))
	var trolley: Vector2 = top - Vector2(reach * (0.55 + 0.3 * sin(_time * 0.6)), 0)
	var hook: Vector2 = trolley + Vector2(sin(_time * 1.7) * 3.0, 26.0)
	draw_line(trolley, hook, Color(1, 1, 1, 0.6), 1.0, true)
	draw_rect(Rect2(hook - Vector2(8, 0), Vector2(16, 6)), Color(0.75, 0.42, 0.3))


func _caption(rect: Rect2, text: String, color: Color) -> void:
	var font: Font = UiKit.FONT_BOLD
	var font_size: int = 13
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, rect.get_center() + Vector2(-width * 0.5, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
