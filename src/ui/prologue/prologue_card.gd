class_name PrologueCard
extends CanvasLayer
## Carte du prologue en haut de l'écran : l'étape (« 3 sur 8 »), ce qu'il faut
## faire, la touche ou le geste qui va avec et une pastille par étape. Au PC,
## elle se range à droite pour laisser les fenêtres au centre. Le mot de la
## fin a son propre bouton.

signal skip_requested
signal outro_closed

const WIDTH: float = 600.0
const DOCKED_WIDTH: float = 420.0
## Le mot de la fin se ferme tout seul au bout de ce temps.
const OUTRO_SECONDS: float = 14.0

var _panel: PanelContainer
var _step_label: Label
var _title: Label
var _text: Label
var _hint: Label
var _dots: HBoxContainer
var _skip: Button
var _done_button: Button
var _docked: bool = false
var _outro_hint: Label
var _outro_left: float = 0.0


func _init() -> void:
	name = "PrologueCard"
	layer = 45
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_panel.add_theme_stylebox_override("panel", UiKit.glass(18, 18, Color(0.05, 0.04, 0.12, 0.9), Color(UiKit.CYAN, 0.6)))
	add_child(_panel)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(rows)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(head)
	head.add_child(UiKit.pill("PROLOGUE", UiKit.CYAN, 12))
	_step_label = UiKit.label("", 14, UiKit.TEXT_MUTED, UiKit.FONT_BOLD)
	_step_label.name = "Step"
	_step_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_step_label)
	_skip = Button.new()
	_skip.name = "Skip"
	_skip.text = "Passer le prologue"
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.add_theme_font_size_override("font_size", 13)
	_skip.add_theme_color_override("font_color", UiKit.TEXT_FAINT)
	_skip.add_theme_color_override("font_hover_color", UiKit.TEXT)
	_skip.pressed.connect(func() -> void: skip_requested.emit())
	head.add_child(_skip)
	_title = UiKit.label("", 24, UiKit.TEXT, UiKit.FONT_BLACK)
	_title.name = "Title"
	rows.add_child(_title)
	_text = UiKit.label("", 16, UiKit.TEXT_MUTED)
	_text.name = "Text"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_text)
	_hint = UiKit.label("", 15, UiKit.CYAN, UiKit.FONT_BOLD)
	_hint.name = "Hint"
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_hint)
	_dots = HBoxContainer.new()
	_dots.name = "Dots"
	_dots.add_theme_constant_override("separation", 6)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(_dots)
	_done_button = UiKit.menu_button("C'est parti !", true, 48)
	_done_button.name = "Done"
	_done_button.visible = false
	_done_button.pressed.connect(_close_outro)
	rows.add_child(_done_button)
	_outro_hint = UiKit.label("ou appuyez sur E", 13, UiKit.TEXT_FAINT)
	_outro_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outro_hint.visible = false
	rows.add_child(_outro_hint)
	_layout()
	get_viewport().size_changed.connect(_layout)


func show_step(index: int, total: int, step: PrologueStep, touch: bool) -> void:
	_done_button.visible = false
	_outro_hint.visible = false
	_skip.visible = true
	_hint.visible = true
	_dots.visible = true
	_step_label.text = "Étape %d sur %d" % [index + 1, total]
	_title.text = step.title
	_text.text = step.text
	_hint.text = step.hand_hint if VrMode.active else step.touch_hint if touch else step.hint
	_fill_dots(index, total)
	visible = true
	UiKit.reveal(_panel, 0.0, 0.97)


func show_outro(title: String, text: String) -> void:
	_step_label.text = "Terminé"
	_title.text = title
	_text.text = text
	_hint.visible = false
	_dots.visible = false
	_skip.visible = false
	_done_button.visible = true
	_outro_hint.visible = not TouchInput.is_enabled()
	_outro_left = OUTRO_SECONDS
	visible = true
	UiKit.reveal(_panel, 0.0, 0.9)


## Range la carte à droite (PC ouvert) ou la remet en haut au milieu.
func set_docked(value: bool) -> void:
	_docked = value
	_layout()


func panel() -> Control:
	return _panel


func title_text() -> String:
	return _title.text


func hint_text() -> String:
	return _hint.text if _hint.visible else ""


func step_text() -> String:
	return _step_label.text


func is_outro() -> bool:
	return visible and _done_button.visible


func close_outro() -> void:
	_close_outro()


func _close_outro() -> void:
	if not is_outro():
		return
	visible = false
	_done_button.visible = false
	_outro_hint.visible = false
	outro_closed.emit()


func _process(delta: float) -> void:
	if is_outro():
		_outro_left -= delta
		if _outro_left <= 0.0:
			_close_outro()


func _input(event: InputEvent) -> void:
	if is_outro() and (event.is_action_pressed(InputActions.INTERACT) or event.is_action_pressed(&"ui_accept")):
		get_viewport().set_input_as_handled()
		_close_outro()


func _fill_dots(index: int, total: int) -> void:
	for child: Node in _dots.get_children():
		_dots.remove_child(child)
		child.queue_free()
	for i: int in total:
		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(28 if i == index else 14, 6)
		dot.color = UiKit.MINT if i < index else (UiKit.CYAN if i == index else Color(1, 1, 1, 0.16))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dots.add_child(dot)


func _layout() -> void:
	if _panel == null:
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720)
	var width: float = minf(DOCKED_WIDTH if _docked else WIDTH, screen.x - 24.0)
	_panel.custom_minimum_size = Vector2(width, 0)
	_panel.size = Vector2(width, 0)
	_text.custom_minimum_size = Vector2(width - 40.0, 0)
	_hint.custom_minimum_size = Vector2(width - 40.0, 0)
	_panel.position = Vector2(screen.x - width - 18.0, 74.0) if _docked else Vector2((screen.x - width) * 0.5, 16.0)
