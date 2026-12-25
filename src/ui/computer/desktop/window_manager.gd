class_name WindowManager
extends Control
## Zone du bureau où vivent les fenêtres d'applications : une seule fenêtre par
## application, ouverture en cascade, premier plan au clic, réduction et
## fermeture. L'ordre des enfants est l'ordre d'affichage (le dernier est devant).

signal windows_changed
signal message(text: String, is_error: bool)
## Une fenêtre neuve vient de s'ouvrir, ou une fenêtre vient d'être fermée.
signal window_opened(app_id: StringName)
signal window_closed(app_id: StringName)

const CASCADE_ORIGIN: Vector2 = Vector2(170, 36)
const CASCADE_STEP: Vector2 = Vector2(36, 32)
const CASCADE_SLOTS: int = 6

var _session: GameSession
var _windows: Dictionary[StringName, OsWindow] = {}
## Ordre d'ouverture, pour que les boutons de la barre des tâches ne bougent pas.
var _order: Array[StringName] = []
var _opened_count: int = 0
## Ouvre toujours les fenêtres en plein écran (téléphones). Sur un petit écran,
## une fenêtre qui ne tient pas s'ouvre aussi en plein écran.
var always_maximize: bool = GraphicsController.is_mobile() or VrMode.active


func _init() -> void:
	name = "Windows"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_fit_maximized)


func bind(session: GameSession) -> void:
	_session = session


## Ouvre l'application, ou ramène sa fenêtre au premier plan si elle existe.
func open_app(app_id: StringName) -> OsWindow:
	if _windows.has(app_id):
		var existing: OsWindow = _windows[app_id]
		restore(existing)
		return existing
	var app: OsApp = OsApps.find(app_id)
	if app == null:
		push_error("Application inconnue : %s" % app_id)
		return null
	var page: OsAppPage = app.create_page()
	page.bind(_session)
	page.message.connect(func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	page.app_requested.connect(func(other: StringName) -> void: open_app(other))
	var window: OsWindow = OsWindow.build(app, page)
	window.focus_requested.connect(focus)
	window.minimize_requested.connect(minimize)
	window.close_requested.connect(close_window)
	add_child(window)
	if should_maximize(app.window_size):
		window.maximize(size)
	else:
		window.size = roomy_size(app.window_size)
		window.move_to(_cascade_position(window.size))
	_windows[app_id] = window
	_order.append(app_id)
	_opened_count += 1
	window.refresh()
	focus(window)
	window_opened.emit(app_id)
	return window


func focus(window: OsWindow) -> void:
	window.visible = true
	move_child(window, -1)
	_update_active()


func minimize(window: OsWindow) -> void:
	window.visible = false
	_update_active()


func restore(window: OsWindow) -> void:
	if not window.visible:
		window.refresh()
	focus(window)


func close_window(window: OsWindow) -> void:
	var app_id: StringName = window.app.id
	_windows.erase(app_id)
	_order.erase(app_id)
	remove_child(window)
	window.queue_free()
	_update_active()
	window_closed.emit(app_id)


func close_all() -> void:
	for app_id: StringName in _order.duplicate():
		close_window(_windows[app_id])


## Clic sur un bouton de la barre des tâches : comme sous Windows, il ouvre une
## fenêtre réduite, réduit la fenêtre active, et met les autres au premier plan.
func toggle_from_taskbar(app_id: StringName) -> void:
	if not _windows.has(app_id):
		open_app(app_id)
		return
	var window: OsWindow = _windows[app_id]
	if not window.visible:
		restore(window)
	elif window.is_active():
		minimize(window)
	else:
		focus(window)


## Les pages ouvertes se reconstruisent ; les fenêtres réduites attendent
## d'être rouvertes pour le faire.
func refresh_visible() -> void:
	for window: OsWindow in _windows.values():
		if window.visible:
			window.refresh()


func window_of(app_id: StringName) -> OsWindow:
	return _windows.get(app_id) as OsWindow


func is_open(app_id: StringName) -> bool:
	return _windows.has(app_id)


func is_minimized(app_id: StringName) -> bool:
	return _windows.has(app_id) and not _windows[app_id].visible


func open_apps() -> Array[StringName]:
	return _order.duplicate()


func active_app() -> StringName:
	for i: int in range(get_child_count() - 1, -1, -1):
		var candidate: OsWindow = get_child(i) as OsWindow
		if candidate != null and candidate.visible:
			return candidate.app.id
	return &""


func _update_active() -> void:
	var active: StringName = active_app()
	for window_id: StringName in _windows:
		_windows[window_id].set_active(window_id == active)
	windows_changed.emit()


## Taille d'ouverture : au moins celle prévue par l'appli, et jusqu'aux trois
## quarts de la place libre à droite des icônes, pour ne pas laisser un grand
## vide sur un écran large.
func roomy_size(window_size: Vector2) -> Vector2:
	var icons: float = DesktopIcons.width_for(OsApps.all().size(), size.y - 2.0 * DesktopIcons.MARGIN) + 16.0
	var free: Vector2 = Vector2(maxf(0.0, size.x - icons - CASCADE_STEP.x * CASCADE_SLOTS), maxf(0.0, size.y - CASCADE_ORIGIN.y - 24.0))
	return Vector2(clampf(free.x * 0.85, window_size.x, maxf(window_size.x, free.x)),
			clampf(free.y, minf(window_size.y, free.y), maxf(window_size.y, free.y)))


func should_maximize(window_size: Vector2) -> bool:
	return always_maximize or window_size.x > size.x or window_size.y > size.y


func _fit_maximized() -> void:
	for window: OsWindow in _windows.values():
		if window.maximized:
			window.maximize(size)


## En cascade, à droite des colonnes d'icônes du bureau quand la place le
## permet (sinon on recule, sans sortir de l'écran).
func _cascade_position(window_size: Vector2) -> Vector2:
	var icons: float = DesktopIcons.width_for(OsApps.all().size(), size.y - 2.0 * DesktopIcons.MARGIN) + 16.0
	var origin: Vector2 = Vector2(maxf(CASCADE_ORIGIN.x, icons), CASCADE_ORIGIN.y)
	var at: Vector2 = origin + CASCADE_STEP * float(_opened_count % CASCADE_SLOTS)
	at.x = clampf(at.x, 0.0, maxf(0.0, size.x - window_size.x - 8.0))
	at.y = clampf(at.y, 0.0, maxf(0.0, size.y - window_size.y))
	return at


## Un clic n'importe où dans une fenêtre la met au premier plan, avant que le
## bouton cliqué ne réagisse. L'événement n'est pas consommé.
func _input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or not is_visible_in_tree():
		return
	var mouse: Vector2 = get_global_mouse_position()
	if not get_global_rect().has_point(mouse):
		return
	for i: int in range(get_child_count() - 1, -1, -1):
		var candidate: OsWindow = get_child(i) as OsWindow
		if candidate != null and candidate.visible and candidate.get_global_rect().has_point(mouse):
			if not candidate.is_active():
				focus(candidate)
			return
