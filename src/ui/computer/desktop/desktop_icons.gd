class_name DesktopIcons
extends VFlowContainer
## Icônes du bureau, une par application installée, en colonnes depuis le coin
## en haut à gauche : quand une colonne est pleine, la suivante commence à côté.

const MARGIN: float = 24.0

signal app_requested(app_id: StringName)

var _icons: Dictionary[StringName, DesktopIcon] = {}
var _group: ButtonGroup = ButtonGroup.new()


func _init() -> void:
	name = "Icons"
	add_theme_constant_override("v_separation", 8)
	add_theme_constant_override("h_separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_LEFT_WIDE)
	offset_left = MARGIN
	offset_top = MARGIN
	offset_right = MARGIN + DesktopIcon.SIZE.x
	offset_bottom = -(Taskbar.HEIGHT + MARGIN)
	for app: OsApp in OsApps.all():
		var item: DesktopIcon = DesktopIcon.build(app, _group)
		item.activated.connect(func(app_id: StringName) -> void: app_requested.emit(app_id))
		add_child(item)
		_icons[app.id] = item


## Largeur prise par `count` icônes rangées en colonnes dans `height` pixels.
static func width_for(count: int, height: float) -> float:
	var separation: float = 8.0
	var per_column: int = maxi(1, floori((height + separation) / (DesktopIcon.SIZE.y + separation)))
	var columns: int = ceili(float(count) / per_column)
	return MARGIN + columns * DesktopIcon.SIZE.x + (columns - 1) * separation


func icon_of(app_id: StringName) -> DesktopIcon:
	return _icons.get(app_id) as DesktopIcon


## Ne montre que les applis débloquées (voir `AppUnlocks`).
func show_only(app_ids: Array[StringName]) -> void:
	for app_id: StringName in _icons:
		_icons[app_id].visible = app_ids.has(app_id)


func set_new(app_id: StringName, value: bool) -> void:
	if _icons.has(app_id):
		_icons[app_id].set_new(value)


func set_badge(app_id: StringName, count: int) -> void:
	if _icons.has(app_id):
		_icons[app_id].set_badge(count)
