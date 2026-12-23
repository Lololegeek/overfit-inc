class_name Taskbar
extends PanelContainer
## Barre des tâches en bas de l'écran : bouton Démarrer, un bouton par
## application ouverte (la fenêtre active est soulignée, une fenêtre réduite est
## grisée) et zone de notification.

signal start_pressed
signal app_pressed(app_id: StringName)

const HEIGHT: float = 52.0

var start_button: Button
var tray: SystemTray
var _apps_row: HBoxContainer
var _buttons: Dictionary[StringName, Button] = {}


func _init() -> void:
	name = "Taskbar"
	custom_minimum_size = Vector2(0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box: StyleBoxFlat = OsStyle.panel(OsStyle.BAR_FILL, Color(1, 1, 1, 0.08), 8)
	box.set_corner_radius_all(0)
	box.content_margin_left = 10
	box.content_margin_right = 18
	box.border_width_left = 0
	box.border_width_right = 0
	box.border_width_bottom = 0
	add_theme_stylebox_override("panel", box)
	var row: HBoxContainer = OsStyle.row(8)
	add_child(row)
	start_button = OsStyle.button("Démarrer", true)
	start_button.name = "StartButton"
	start_button.custom_minimum_size = Vector2(112, 0)
	start_button.pressed.connect(func() -> void: start_pressed.emit())
	row.add_child(start_button)
	_apps_row = OsStyle.row(6)
	_apps_row.name = "Apps"
	_apps_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_apps_row)
	tray = SystemTray.new()
	row.add_child(tray)


## Reflète l'état des fenêtres : boutons dans l'ordre d'ouverture.
func sync(windows: WindowManager) -> void:
	OsStyle.clear(_apps_row)
	_buttons.clear()
	var active: StringName = windows.active_app()
	for app_id: StringName in windows.open_apps():
		var app: OsApp = OsApps.find(app_id)
		var button: Button = OsStyle.button(app.title)
		button.name = "Task_%s" % app_id
		button.custom_minimum_size = Vector2(170, 0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_constant_override("h_separation", 0)
		for state: String in ["normal", "hover", "pressed"]:
			var box: StyleBoxFlat = (button.get_theme_stylebox(state) as StyleBoxFlat).duplicate() as StyleBoxFlat
			box.content_margin_left = 44
			button.add_theme_stylebox_override(state, box)
		var icon: OsIcon = OsIcon.create(app, 26)
		icon.position = Vector2(10, 6)
		button.add_child(icon)
		button.pressed.connect(func() -> void: app_pressed.emit(app_id))
		if app_id == active:
			var active_box: StyleBoxFlat = OsStyle.panel(Color(OsStyle.ACCENT, 0.22), Color(OsStyle.ACCENT, 0.8), 8)
			active_box.set_corner_radius_all(10)
			active_box.content_margin_left = 44
			button.add_theme_stylebox_override("normal", active_box)
		elif windows.is_minimized(app_id):
			button.add_theme_color_override("font_color", OsStyle.TEXT_FAINT)
		_apps_row.add_child(button)
		_buttons[app_id] = button


func button_of(app_id: StringName) -> Button:
	return _buttons.get(app_id) as Button
