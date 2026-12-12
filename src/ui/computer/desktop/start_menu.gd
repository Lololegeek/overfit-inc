class_name StartMenu
extends PanelContainer
## Menu Démarrer : liste des applications et « Se lever du bureau ». Il se
## ferme après un choix ou un clic ailleurs.

signal app_chosen(app_id: StringName)
signal stand_up_chosen

const WIDTH: float = 340.0

## Bouton qui ouvre le menu : un clic dessus ne compte pas comme « ailleurs ».
var anchor_button: Control


func _init() -> void:
	name = "StartMenu"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(WIDTH, 0)
	var box: StyleBoxFlat = OsStyle.panel(OsStyle.WINDOW_FILL, Color(1, 1, 1, 0.12), 14)
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 14
	add_theme_stylebox_override("panel", box)
	var rows: VBoxContainer = OsStyle.column(6)
	add_child(rows)
	rows.add_child(OsStyle.label("Overfit OS", OsStyle.SIZE_TITLE))
	rows.add_child(OsStyle.label("Session : fondateur, PDG, stagiaire et support niveau 1.",
			OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	rows.add_child(HSeparator.new())
	for app: OsApp in OsApps.all():
		rows.add_child(_entry(app))
	rows.add_child(HSeparator.new())
	var stand_up: Button = OsStyle.button("Se lever du bureau")
	stand_up.name = "StandUp"
	stand_up.alignment = HORIZONTAL_ALIGNMENT_LEFT
	stand_up.pressed.connect(func() -> void:
		close()
		stand_up_chosen.emit())
	rows.add_child(stand_up)


func toggle() -> void:
	visible = not visible


func close() -> void:
	visible = false


func _entry(app: OsApp) -> Button:
	var button: Button = OsStyle.button("")
	button.name = "Start_%s" % app.id
	button.custom_minimum_size = Vector2(0, 52)
	var row: HBoxContainer = OsStyle.row(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	button.add_child(row)
	row.add_child(OsStyle.app_badge(app.icon_text, app.icon_color, 34, 12))
	var texts: VBoxContainer = OsStyle.column(0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	var title: Label = OsStyle.label(app.title, OsStyle.SIZE_BODY)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var subtitle: Label = OsStyle.label(app.subtitle, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(title)
	texts.add_child(subtitle)
	row.add_child(texts)
	button.pressed.connect(func() -> void:
		close()
		app_chosen.emit(app.id))
	return button


func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if not visible or click == null or not click.pressed:
		return
	var mouse: Vector2 = get_global_mouse_position()
	if get_global_rect().has_point(mouse):
		return
	if anchor_button != null and anchor_button.get_global_rect().has_point(mouse):
		return
	close()
