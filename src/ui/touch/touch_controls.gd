class_name TouchControls
extends CanvasLayer
## Commandes tactiles pour jouer au téléphone : joystick à gauche, regard en
## glissant à droite, boutons Interagir (E), pause du temps, vitesse et menu.
## Elles n'apparaissent que lorsque le joueur marche (pas assis au PC, pas en
## pause ni en train de dormir).

signal looked(relative: Vector2)
signal speed_cycle_requested

const MARGIN: float = 36.0

var joystick: TouchJoystick
var look_area: TouchLookArea
var interact_button: TouchActionButton
var time_button: TouchActionButton
var speed_button: TouchActionButton
var menu_button: TouchActionButton
## Au volant seulement.
var view_button: TouchActionButton
var horn_button: TouchActionButton
var _player: FirstPersonPlayer


func _init() -> void:
	name = "TouchControls"
	layer = 3
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root: Control = Control.new()
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	look_area = TouchLookArea.new()
	look_area.anchor_left = 0.45
	look_area.anchor_right = 1.0
	look_area.anchor_bottom = 1.0
	look_area.looked.connect(func(relative: Vector2) -> void: looked.emit(relative))
	root.add_child(look_area)
	joystick = TouchJoystick.new()
	joystick.anchor_top = 0.35
	joystick.anchor_right = 0.4
	joystick.anchor_bottom = 1.0
	root.add_child(joystick)
	interact_button = _corner_button(root, "E", InputActions.INTERACT, Vector2(1, 1), Vector2(0, 0), 64.0)
	time_button = _corner_button(root, "II", InputActions.TIME_TOGGLE_PAUSE, Vector2(1, 0), Vector2(-1, 0), 40.0)
	speed_button = _corner_button(root, "»", &"", Vector2(1, 0), Vector2(-2, 0), 40.0)
	speed_button.tapped.connect(func() -> void: speed_cycle_requested.emit())
	menu_button = _corner_button(root, "Menu", InputActions.PAUSE_MENU, Vector2(1, 0), Vector2(0, 0), 40.0)
	view_button = _corner_button(root, "Vue", InputActions.CAR_VIEW, Vector2(1, 1), Vector2(-1.55, 0), 40.0)
	horn_button = _corner_button(root, "Tut", InputActions.HORN, Vector2(1, 1), Vector2(0, -1.5), 40.0)
	view_button.visible = false
	horn_button.visible = false


func bind(player: FirstPersonPlayer) -> void:
	_player = player


func _process(_delta: float) -> void:
	var active: bool = _player != null and (_player.is_walking() or _player.is_driving()) and not get_tree().paused
	if visible != active:
		visible = active
	var at_wheel: bool = _player != null and _player.is_driving()
	if view_button.visible != at_wheel:
		view_button.visible = at_wheel
		horn_button.visible = at_wheel


## Bouton collé à un coin : `corner` (0 ou 1 en x et y) choisit le coin,
## `slot` le décale d'autant de boutons vers l'intérieur.
func _corner_button(root: Control, caption_text: String, game_action: StringName, corner: Vector2,
		slot: Vector2, radius: float) -> TouchActionButton:
	var button: TouchActionButton = TouchActionButton.build(caption_text, game_action, radius)
	button.name = "Button_%s" % (String(game_action) if game_action != &"" else "speed")
	var diameter: float = radius * 2.0
	button.anchor_left = corner.x
	button.anchor_right = corner.x
	button.anchor_top = corner.y
	button.anchor_bottom = corner.y
	var step: float = diameter + 18.0
	var x: float = (-MARGIN - diameter if corner.x > 0.5 else MARGIN) + slot.x * step
	var y: float = (-MARGIN - diameter if corner.y > 0.5 else MARGIN) + slot.y * step
	button.offset_left = x
	button.offset_top = y
	button.offset_right = x + diameter
	button.offset_bottom = y + diameter
	root.add_child(button)
	return button
