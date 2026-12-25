class_name VrWatch
extends Node3D
## La montre, au poignet de la main non dominante : on tourne le poignet vers soi, elle s'allume
## avec l'heure, la trésorerie, la vitesse du temps et le menu, et on appuie
## dessus de l'autre index.

signal speed_chosen(speed: TimeScale.Speed)
signal menu_pressed
signal posture_toggled
signal recenter_pressed

const CANVAS: Vector2i = Vector2i(390, 540)
const PIXEL: float = 0.00042
const LIFT: float = 0.055
## L'affichage flotte au-dessus du poignet, sans cacher le cadran.
const RISE: float = 0.135
## Cosinus de l'angle entre le dos du poignet et l'œil : seuils d'allumage.
const SHOW_AT: float = 0.62
const HIDE_AT: float = 0.42
const FAR: float = 0.75
const SPEEDS: Dictionary[TimeScale.Speed, String] = {
	TimeScale.Speed.PAUSED: "❚❚",
	TimeScale.Speed.X1: "x1",
	TimeScale.Speed.X2: "x2",
	TimeScale.Speed.X3: "x3",
}

var screen: VrScreen
var status: HudStatusCard = HudStatusCard.new()
## Niveau, réputation et objectif du moment.
var company: HudCompanyCard = HudCompanyCard.new()
var _canvas: SubViewport = SubViewport.new()
var _open: float = 0.0
var _wanted: bool = false
var _posture: Button
## La vraie montre, toujours visible au poignet.
var _case: WristWatch = WristWatch.new()


func _init() -> void:
	name = "Watch"


func _ready() -> void:
	_canvas.name = "Canvas"
	_canvas.size = CANVAS * 2
	_canvas.size_2d_override = CANVAS
	_canvas.size_2d_override_stretch = true
	_canvas.transparent_bg = true
	_canvas.disable_3d = true
	_canvas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_canvas)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	rows.add_theme_constant_override("separation", 8)
	_canvas.add_child(rows)
	rows.alignment = BoxContainer.ALIGNMENT_END
	rows.add_child(company)
	rows.add_child(status)
	var speeds: HBoxContainer = _row(rows)
	for speed: TimeScale.Speed in SPEEDS:
		_button(speeds, SPEEDS[speed], func() -> void: speed_chosen.emit(speed))
	var tools: HBoxContainer = _row(rows)
	_button(tools, "Menu", func() -> void: menu_pressed.emit())
	_posture = _button(tools, "Jouer assis", func() -> void: posture_toggled.emit())
	_button(tools, "Recentrer", func() -> void: recenter_pressed.emit())
	screen = VrScreen.create(_canvas, Rect2(Vector2.ZERO, Vector2(CANVAS)), PIXEL)
	add_child(screen)
	screen.top_level = true
	_case.top_level = true
	add_child(_case)
	_show(0.0)


func set_seated(value: bool) -> void:
	_posture.text = "Jouer debout" if value else "Jouer assis"


## L'heure du jeu, dans l'affichage comme sur les aiguilles.
func set_clock(clock: GameClock) -> void:
	status.set_clock(clock)
	_case.show_time(clock.day_fraction() * GameClock.HOURS_PER_DAY)


func is_shown() -> bool:
	return _open > 0.6


## Suit le poignet ; s'ouvre quand on le regarde.
func follow(hand: VrHand, head: Vector3, delta: float) -> void:
	_case.visible = hand.pose.valid
	if hand.pose.valid:
		var frame: Transform3D = hand.frame()
		var wrist: Vector3 = hand.point(VrHandPose.WRIST)
		var back: Vector3 = frame.basis.y
		_case.global_transform = WristWatch.placed(hand.cuff(), hand.side)
		var to_eye: Vector3 = head - wrist
		var facing: float = back.dot(to_eye.normalized())
		_wanted = hand.is_free() and to_eye.length() < FAR and facing > (HIDE_AT if _wanted else SHOW_AT)
		if _open > 0.0 or _wanted:
			var at: Vector3 = wrist + back * LIFT + Vector3.UP * RISE
			screen.global_transform = Transform3D(Basis.looking_at(at - head, Vector3.UP), at)
	else:
		_wanted = false
	_show(move_toward(_open, 1.0 if _wanted else 0.0, delta * 6.0))


func _show(amount: float) -> void:
	_open = amount
	screen.visible = amount > 0.01
	screen.scale = Vector3.ONE * lerpf(0.5, 1.0, amount)
	screen.set_opacity(amount)
	_canvas.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if screen.visible else SubViewport.UPDATE_DISABLED


func _row(rows: VBoxContainer) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	rows.add_child(row)
	return row


func _button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button: Button = UiKit.menu_button(text, false, 52)
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(action)
	button.add_theme_stylebox_override("normal", UiKit.glass(12, 8, Color(0.09, 0.075, 0.18, 0.96)))
	row.add_child(button)
	return button
