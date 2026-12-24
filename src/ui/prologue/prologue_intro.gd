class_name PrologueIntro
extends CanvasLayer
## Ouverture d'une nouvelle partie, comme au cinéma : écran noir, les phrases
## de l'histoire qui apparaissent une à une, puis le choix de jouer le
## prologue guidé ou de le passer. Un clic accélère le texte.

signal chosen(play: bool)

const LINE_SECONDS: float = 2.6
const FADE_SECONDS: float = 0.7

var _black: ColorRect
var _lines: VBoxContainer
var _buttons: HBoxContainer
var _play: Button
var _skip: Button
var _shown: Array[Label] = []
var _sequence: Tween


func _init() -> void:
	name = "PrologueIntro"
	layer = 55
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_black = ColorRect.new()
	_black.color = Color(0.015, 0.012, 0.03)
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_STOP
	_black.gui_input.connect(_on_click)
	add_child(_black)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 34)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	_lines = VBoxContainer.new()
	_lines.name = "Lines"
	_lines.add_theme_constant_override("separation", 18)
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_lines)
	_buttons = HBoxContainer.new()
	_buttons.name = "Buttons"
	_buttons.add_theme_constant_override("separation", 18)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.modulate.a = 0.0
	column.add_child(_buttons)
	_play = UiKit.menu_button("Jouer le prologue", true, 56)
	_play.name = "Play"
	_play.custom_minimum_size = Vector2(300, 56)
	_play.pressed.connect(_choose.bind(true))
	_buttons.add_child(_play)
	_skip = UiKit.menu_button("Passer (je connais le jeu)", false, 56)
	_skip.name = "Skip"
	_skip.custom_minimum_size = Vector2(300, 56)
	_skip.pressed.connect(_choose.bind(false))
	_buttons.add_child(_skip)


func play(lines: PackedStringArray) -> void:
	for child: Node in _lines.get_children():
		_lines.remove_child(child)
		child.queue_free()
	_shown.clear()
	for i: int in lines.size():
		var label: Label = UiKit.label(lines[i], 30 if i < lines.size() - 1 else 40, UiKit.TEXT if i < lines.size() - 1 else UiKit.GOLD,
				UiKit.FONT_BOLD if i < lines.size() - 1 else UiKit.FONT_BLACK)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(860, 0)
		label.modulate.a = 0.0
		_lines.add_child(label)
		_shown.append(label)
	_buttons.modulate.a = 0.0
	_set_buttons_enabled(false)
	visible = true
	_sequence = create_tween()
	for label: Label in _shown:
		_sequence.tween_property(label, "modulate:a", 1.0, FADE_SECONDS)
		_sequence.tween_interval(LINE_SECONDS - FADE_SECONDS)
	_sequence.tween_callback(_show_buttons)


func is_waiting_for_choice() -> bool:
	return visible and not _play.disabled


func line_texts() -> PackedStringArray:
	var texts: PackedStringArray = []
	for label: Label in _shown:
		texts.append(label.text)
	return texts


## Tout le texte d'un coup, et le choix.
func hurry() -> void:
	if _sequence != null and _sequence.is_valid():
		_sequence.kill()
	for label: Label in _shown:
		label.modulate.a = 1.0
	_show_buttons()


func _show_buttons() -> void:
	_set_buttons_enabled(true)
	var tween: Tween = create_tween()
	tween.tween_property(_buttons, "modulate:a", 1.0, 0.4)


func _set_buttons_enabled(value: bool) -> void:
	_play.disabled = not value
	_skip.disabled = not value


func _choose(play_it: bool) -> void:
	if not is_waiting_for_choice():
		return
	var tween: Tween = create_tween()
	tween.tween_property(_black, "modulate:a", 0.0, 0.6)
	tween.parallel().tween_property(_lines, "modulate:a", 0.0, 0.4)
	tween.parallel().tween_property(_buttons, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func() -> void:
		visible = false
		_black.modulate.a = 1.0
		_lines.modulate.a = 1.0)
	chosen.emit(play_it)


func choose(play_it: bool) -> void:
	hurry()
	_choose(play_it)


func _on_click(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
			or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	if pressed and not is_waiting_for_choice():
		hurry()
