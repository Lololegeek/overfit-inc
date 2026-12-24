class_name VrKeyboard
extends Node3D
## Clavier AZERTY posé sous l'écran : il apparaît quand un champ de texte attend
## une saisie, et se tape du doigt ou au rayon. Il a sa propre surface, pour ne
## rien cacher et ne pas voler la saisie au champ.

const SIZE: Vector2i = Vector2i(940, 372)
const PIXEL: float = 0.00052
const KEY_SIZE: Vector2 = Vector2(78, 62)
const GAP: int = 8
const ROWS: PackedStringArray = ["1234567890", "azertyuiop", "qsdfghjklm", "wxcvbn'-_."]
const DROP: float = 0.29
const AHEAD: float = 0.16
const LEAN_BACK: float = -0.7

var screen: VrScreen
var _surface: SubViewport = SubViewport.new()
var _target: SubViewport
var _letters: Array[Button] = []
var _shift: Button
var _capital: bool = true


func setup(target: SubViewport) -> void:
	name = "Keyboard"
	_target = target
	_surface.name = "Keys"
	_surface.size = Vector2i(Vector2(SIZE) * 1.3)
	_surface.size_2d_override = SIZE
	_surface.size_2d_override_stretch = true
	_surface.disable_3d = true
	_surface.transparent_bg = true
	_surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_surface)
	_build()
	screen = VrScreen.create(_surface, Rect2(Vector2.ZERO, Vector2(SIZE)), PIXEL)
	screen.set_priority(13)
	screen.visible = false
	add_child(screen)
	screen.top_level = true


## Champ qui attend une saisie, ou null.
func field() -> LineEdit:
	var focus: LineEdit = _target.gui_get_focus_owner() as LineEdit
	return focus if focus != null and focus.is_editing() and focus.is_visible_in_tree() else null


## Suit l'écran `panel`, juste dessous, incliné comme un vrai clavier.
func follow(panel: VrScreen) -> void:
	var wanted: bool = panel.visible and field() != null
	if wanted and not screen.visible:
		_set_capital(field().text.is_empty())
	screen.visible = wanted
	_surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS if wanted else SubViewport.UPDATE_DISABLED
	if not wanted:
		return
	var pose: Transform3D = panel.global_transform.orthonormalized()
	screen.global_transform = pose * Transform3D(Basis(Vector3.RIGHT, LEAN_BACK), Vector3(0.0, -DROP, AHEAD))


func press(key: String) -> void:
	_send(KEY_UNKNOWN, key.to_upper() if _capital else key)
	_set_capital(false)


func erase() -> void:
	_send(KEY_BACKSPACE)


func validate() -> void:
	_send(KEY_ENTER)
	var left: LineEdit = field()
	if left != null:
		left.unedit()


func _send(code: Key, letter: String = "") -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = letter.unicode_at(0) if not letter.is_empty() else 0
		event.pressed = pressed
		_target.push_input(event, true)


func _set_capital(value: bool) -> void:
	_capital = value
	_shift.set_pressed_no_signal(value)
	for button: Button in _letters:
		button.text = button.text.to_upper() if value else button.text.to_lower()


func _build() -> void:
	var back: PanelContainer = PanelContainer.new()
	back.size = SIZE
	back.add_theme_stylebox_override("panel", UiKit.glass(22, 14, Color(0.05, 0.045, 0.11, 0.97)))
	_surface.add_child(back)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", GAP)
	back.add_child(rows)
	for letters: String in ROWS:
		var row: HBoxContainer = _row(rows)
		for letter: String in letters:
			var button: Button = _key(row, letter, KEY_SIZE.x)
			button.pressed.connect(press.bind(letter))
			_letters.append(button)
	var last: HBoxContainer = _row(rows)
	_shift = _key(last, "Maj", 120.0)
	_shift.toggle_mode = true
	_shift.toggled.connect(_set_capital)
	_key(last, "Espace", 400.0).pressed.connect(press.bind(" "))
	_key(last, "Effacer", 150.0).pressed.connect(erase)
	_key(last, "Valider", 150.0).pressed.connect(validate)


func _row(parent: Control) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", GAP)
	parent.add_child(row)
	return row


func _key(row: HBoxContainer, text: String, width: float) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(width, KEY_SIZE.y)
	button.add_theme_font_size_override("font_size", 26 if text.length() == 1 else 19)
	row.add_child(button)
	return button
