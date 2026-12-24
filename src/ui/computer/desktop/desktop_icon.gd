class_name DesktopIcon
extends Button
## Icône d'application sur le bureau : un clic la sélectionne, un double-clic
## ou un nouveau clic sur l'icône déjà sélectionnée ouvre l'application (un
## simple toucher sur écran tactile). Le second cas rattrape les double-clics
## trop lents, fréquents dans un navigateur qui affiche peu d'images par
## seconde. Une pastille peut signaler des éléments en attente.

signal activated(app_id: StringName)

const SIZE: Vector2 = Vector2(104, 108)

var app_id: StringName
var _badge: Label
var _new_tag: Label


static func build(app: OsApp, group: ButtonGroup) -> DesktopIcon:
	var result: DesktopIcon = DesktopIcon.new()
	result.app_id = app.id
	result.name = "Icon_%s" % app.id
	result.tooltip_text = "%s : %s" % [app.title, app.subtitle]
	result.focus_mode = Control.FOCUS_NONE
	result.toggle_mode = true
	result.button_group = group
	result.custom_minimum_size = SIZE
	result.pressed.connect(func() -> void:
		if TouchInput.is_enabled():
			result.activate())
	result.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	result.add_theme_stylebox_override("hover", OsStyle.panel(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.1), 0))
	result.add_theme_stylebox_override("pressed", OsStyle.panel(Color(OsStyle.ACCENT, 0.22), Color(OsStyle.ACCENT, 0.5), 0))
	result.add_theme_stylebox_override("hover_pressed", OsStyle.panel(Color(OsStyle.ACCENT, 0.28), Color(OsStyle.ACCENT, 0.6), 0))
	var rows: VBoxContainer = OsStyle.column(6)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result.add_child(rows)
	var tile: CenterContainer = CenterContainer.new()
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(OsIcon.create(app, 64))
	rows.add_child(tile)
	var caption: Label = OsStyle.label(app.title, OsStyle.SIZE_SMALL, OsStyle.TEXT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	rows.add_child(caption)
	result._badge = OsStyle.label("", 11, OsStyle.INK)
	result._badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result._badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result._badge.add_theme_stylebox_override("normal", OsStyle.panel(OsStyle.WARNING, Color(0, 0, 0, 0.3), 3))
	result._badge.position = Vector2(SIZE.x - 34, 4)
	result._badge.visible = false
	result.add_child(result._badge)
	result._new_tag = OsStyle.label("NOUVEAU", 10, OsStyle.INK)
	result._new_tag.name = "NewTag"
	result._new_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result._new_tag.add_theme_stylebox_override("normal", OsStyle.panel(OsStyle.SUCCESS, Color(0, 0, 0, 0.3), 3))
	result._new_tag.position = Vector2(2, 2)
	result._new_tag.visible = false
	result.add_child(result._new_tag)
	return result


## Appli arrivée pendant la partie et pas encore ouverte.
func set_new(value: bool) -> void:
	_new_tag.visible = value


func is_new() -> bool:
	return _new_tag.visible


func activate() -> void:
	activated.emit(app_id)


## Nombre d'éléments en attente (offres...) : 0 cache la pastille.
func set_badge(count: int) -> void:
	_badge.visible = count > 0
	_badge.text = str(count) if count < 100 else "99+"


func badge_count_text() -> String:
	return _badge.text if _badge.visible else ""


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT or not click.pressed:
		return
	# Appelé avant que le bouton ne traite le clic : button_pressed dit encore
	# si l'icône était déjà sélectionnée.
	if click.double_click or button_pressed:
		activate()
		accept_event()
