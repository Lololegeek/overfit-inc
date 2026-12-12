class_name WindowTitleBar
extends PanelContainer
## Barre de titre d'une fenêtre : sigle et nom de l'application, boutons réduire
## et fermer. Un glisser avec le bouton gauche déplace la fenêtre.

signal grabbed
signal dragged(delta: Vector2)
signal minimize_pressed
signal close_pressed

const HEIGHT: float = 40.0

var _title: Label
var _dragging: bool = false


static func build(app: OsApp) -> WindowTitleBar:
	var bar: WindowTitleBar = WindowTitleBar.new()
	bar.name = "TitleBar"
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	bar.custom_minimum_size = Vector2(0, HEIGHT)
	var box: StyleBoxFlat = OsStyle.panel(Color(1, 1, 1, 0.04), Color(0, 0, 0, 0), 0)
	box.content_margin_left = 12
	box.content_margin_right = 6
	box.corner_radius_bottom_left = 0
	box.corner_radius_bottom_right = 0
	bar.add_theme_stylebox_override("panel", box)
	var row: HBoxContainer = OsStyle.row(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(row)
	row.add_child(OsStyle.app_badge(app.icon_text, app.icon_color, 22, 10))
	bar._title = OsStyle.label(app.title, OsStyle.SIZE_BODY, OsStyle.TEXT)
	bar._title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar._title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(bar._title)
	var spacer: Control = OsStyle.spacer()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.add_child(bar._control_button("–", "Réduire", bar.minimize_pressed))
	row.add_child(bar._control_button("×", "Fermer", bar.close_pressed))
	return bar


func set_active(active: bool) -> void:
	_title.add_theme_color_override("font_color", OsStyle.TEXT if active else OsStyle.TEXT_MUTED)


func _control_button(glyph: String, tooltip: String, relay: Signal) -> Button:
	var button: Button = OsStyle.button(glyph)
	button.name = tooltip
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(34, 28)
	button.add_theme_font_size_override("font_size", OsStyle.SIZE_BODY)
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	button.pressed.connect(func() -> void: relay.emit())
	return button


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_dragging = click.pressed
		if click.pressed:
			grabbed.emit()
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		dragged.emit(motion.relative)
		accept_event()
