class_name OsWindow
extends PanelContainer
## Fenêtre d'application d'Overfit OS : barre de titre déplaçable, contenu
## défilant (la page de l'application). La fenêtre ne gère pas son ordre
## d'affichage : elle demande au `WindowManager` de la mettre au premier plan.

signal focus_requested(window: OsWindow)
signal minimize_requested(window: OsWindow)
signal close_requested(window: OsWindow)

## Part de la barre de titre qui doit rester visible : on ne perd jamais une
## fenêtre hors de l'écran.
const KEEP_VISIBLE: float = 120.0
const BODY_MARGIN: int = 18

var app: OsApp
var page: OsAppPage
var _title_bar: WindowTitleBar
var _scroll: ScrollContainer
var _active: bool = false
## Fenêtre en plein écran (petits écrans et téléphones) : ni déplaçable ni en cascade.
var maximized: bool = false


static func build(definition: OsApp, content: OsAppPage) -> OsWindow:
	var window: OsWindow = OsWindow.new()
	window.app = definition
	window.page = content
	window.name = "Window_%s" % definition.id
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	window.size = definition.window_size
	var rows: VBoxContainer = OsStyle.column(0)
	window.add_child(rows)
	window._title_bar = WindowTitleBar.build(definition)
	window._title_bar.grabbed.connect(func() -> void: window.focus_requested.emit(window))
	window._title_bar.dragged.connect(window.move_by)
	window._title_bar.minimize_pressed.connect(func() -> void: window.minimize_requested.emit(window))
	window._title_bar.close_pressed.connect(func() -> void: window.close_requested.emit(window))
	rows.add_child(window._title_bar)
	window._scroll = ScrollContainer.new()
	window._scroll.name = "Scroll"
	window._scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	window._scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(window._scroll)
	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, BODY_MARGIN)
	window._scroll.add_child(margin)
	margin.add_child(content)
	window.set_active(false)
	return window


func is_active() -> bool:
	return _active


func set_active(active: bool) -> void:
	_active = active
	add_theme_stylebox_override("panel", OsStyle.window_panel(active))
	_title_bar.set_active(active)


func refresh() -> void:
	page.refresh()


## Déplace la fenêtre en gardant sa barre de titre attrapable dans le bureau.
func move_by(delta: Vector2) -> void:
	move_to(position + delta)


func move_to(target: Vector2) -> void:
	if maximized:
		return
	var area: Vector2 = get_parent_area_size()
	position = Vector2(
			clampf(target.x, KEEP_VISIBLE - size.x, maxf(0.0, area.x - KEEP_VISIBLE)),
			clampf(target.y, 0.0, maxf(0.0, area.y - WindowTitleBar.HEIGHT)))


func scroll_to_top() -> void:
	_scroll.scroll_vertical = 0


## Occupe tout le bureau `area` (au-dessus de la barre des tâches).
func maximize(area: Vector2) -> void:
	maximized = true
	position = Vector2.ZERO
	size = area
