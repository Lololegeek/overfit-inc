class_name DesktopIcons
extends VBoxContainer
## Colonne d'icônes en haut à gauche du bureau, une par application installée.

signal app_requested(app_id: StringName)

var _icons: Dictionary[StringName, DesktopIcon] = {}
var _group: ButtonGroup = ButtonGroup.new()


func _init() -> void:
	name = "Icons"
	add_theme_constant_override("separation", 8)
	position = Vector2(24, 24)
	for app: OsApp in OsApps.all():
		var item: DesktopIcon = DesktopIcon.build(app, _group)
		item.activated.connect(func(app_id: StringName) -> void: app_requested.emit(app_id))
		add_child(item)
		_icons[app.id] = item


func icon_of(app_id: StringName) -> DesktopIcon:
	return _icons.get(app_id) as DesktopIcon


func set_badge(app_id: StringName, count: int) -> void:
	if _icons.has(app_id):
		_icons[app_id].set_badge(count)
