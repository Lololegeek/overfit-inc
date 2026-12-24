class_name StartMenu
extends PanelContainer
## Menu Démarrer : liste des applications et « Se lever du bureau ». Il se
## ferme après un choix ou un clic ailleurs.

signal app_chosen(app_id: StringName)
signal stand_up_chosen

const WIDTH: float = 340.0
## Place prise par le titre, la ligne « à venir » et « Se lever du bureau ».
const HEADER_ROOM: float = 190.0

## Bouton qui ouvre le menu : un clic dessus ne compte pas comme « ailleurs ».
var anchor_button: Control
var _entries: Dictionary[StringName, Button] = {}
var _upcoming: Label
var _scroll: ScrollContainer
var _list: VBoxContainer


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
	# Les applis défilent quand l'écran est trop bas pour toutes les montrer.
	_scroll = ScrollContainer.new()
	_scroll.name = "Apps"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(_scroll)
	_list = OsStyle.column(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	for app: OsApp in OsApps.all():
		var entry: Button = _entry(app)
		_entries[app.id] = entry
		_list.add_child(entry)
	_upcoming = OsStyle.label("", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true)
	_upcoming.name = "Upcoming"
	_upcoming.visible = false
	rows.add_child(_upcoming)
	rows.add_child(HSeparator.new())
	var stand_up: Button = OsStyle.button("Se lever du bureau")
	stand_up.name = "StandUp"
	stand_up.alignment = HORIZONTAL_ALIGNMENT_LEFT
	stand_up.pressed.connect(func() -> void:
		close()
		stand_up_chosen.emit())
	rows.add_child(stand_up)


## Ne liste que les applis débloquées et dit combien arrivent encore.
func show_only(app_ids: Array[StringName]) -> void:
	var hidden: int = 0
	for app_id: StringName in _entries:
		_entries[app_id].visible = app_ids.has(app_id)
		hidden += 0 if app_ids.has(app_id) else 1
	_upcoming.visible = hidden > 0
	if visible:
		fit()
	_upcoming.text = "%d appli%s arriveront avec vos objectifs et vos paliers." % [hidden, "s" if hidden > 1 else ""] \
			if hidden > 1 else "Encore une appli à venir, avec la progression."


func upcoming_text() -> String:
	return _upcoming.text if _upcoming.visible else ""


func toggle() -> void:
	visible = not visible
	if visible:
		fit()


## Ajuste la hauteur à l'écran et colle le menu au-dessus de la barre des tâches.
## Les tailles minimales se recalculent une image plus tard : on attend
## qu'elles soient à jour avant chaque mesure.
func fit() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	var room: float = get_viewport_rect().size.y - Taskbar.HEIGHT - 16.0 - HEADER_ROOM
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, maxf(room, 120.0))
	await get_tree().process_frame
	offset_top = offset_bottom - get_combined_minimum_size().y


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
	row.add_child(OsIcon.create(app, 38))
	var texts: VBoxContainer = OsStyle.column(0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title: Label = OsStyle.label(app.title, OsStyle.SIZE_BODY)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var subtitle: Label = OsStyle.label(app.subtitle, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT)
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.clip_text = true
	subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
