class_name ComputerOverlay
extends CanvasLayer
## Écran du PC quand le joueur est assis au bureau : Overfit OS en plein écran,
## façon vrai système d'exploitation. Fond d'écran, icônes d'applications
## (double-clic pour ouvrir), fenêtres déplaçables, barre des tâches avec menu
## Démarrer et zone de notification. Les fenêtres se reconstruisent quand la
## partie change, uniquement si l'écran est ouvert.

signal stand_up_requested
## Message d'une appli après une action du joueur (réussite ou échec).
signal app_message(text: String, is_error: bool)

var _session: GameSession
var _desktop: Control
var _icons: DesktopIcons
var _windows: WindowManager
var _notifier: OsNotifier
var _start_menu: StartMenu
var _taskbar: Taskbar
## Applis arrivées pendant la partie et pas encore ouvertes.
var _new_apps: Dictionary[StringName, bool] = {}


func _ready() -> void:
	visible = false
	_desktop = %Desktop
	_desktop.add_child(DesktopWallpaper.new())
	_icons = DesktopIcons.new()
	_icons.app_requested.connect(open_app)
	_desktop.add_child(_icons)
	_windows = WindowManager.new()
	_windows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_windows.offset_bottom = -Taskbar.HEIGHT
	_windows.message.connect(func(text: String, is_error: bool) -> void:
		notify(text, is_error)
		app_message.emit(text, is_error))
	_desktop.add_child(_windows)
	_notifier = OsNotifier.new()
	_notifier.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE)
	_notifier.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notifier.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notifier.offset_right = -16
	_notifier.offset_bottom = -Taskbar.HEIGHT - 16
	_desktop.add_child(_notifier)
	_taskbar = Taskbar.new()
	_taskbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	_taskbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_taskbar.start_pressed.connect(_toggle_start_menu)
	_taskbar.app_pressed.connect(_windows.toggle_from_taskbar)
	_desktop.add_child(_taskbar)
	_start_menu = StartMenu.new()
	_start_menu.anchor_button = _taskbar.start_button
	_start_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	_start_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_start_menu.offset_left = 8
	_start_menu.offset_bottom = -Taskbar.HEIGHT - 8
	_start_menu.app_chosen.connect(open_app)
	_start_menu.stand_up_chosen.connect(func() -> void: stand_up_requested.emit())
	_desktop.add_child(_start_menu)
	_windows.windows_changed.connect(func() -> void: _taskbar.sync(_windows))


func bind(session: GameSession) -> void:
	_session = session
	_windows.bind(session)
	session.changed.connect(_on_session_changed)


func open(clock: GameClock) -> void:
	set_clock(clock)
	visible = true
	_start_menu.close()
	_refresh()
	_greet()


func close() -> void:
	visible = false
	_start_menu.close()


func set_clock(clock: GameClock) -> void:
	_taskbar.tray.set_clock(clock)


func set_speed(speed: TimeScale.Speed) -> void:
	_taskbar.tray.set_speed(speed)


## Ouvre une application (ou la ramène au premier plan) et renvoie sa fenêtre.
func open_app(app_id: StringName) -> OsWindow:
	_start_menu.close()
	if _new_apps.erase(app_id):
		_icons.set_new(app_id, false)
	return _windows.open_app(app_id)


## Signale une appli qui vient d'arriver : étiquette « NOUVEAU » sur son icône.
func mark_new(app_id: StringName) -> void:
	_new_apps[app_id] = true
	_icons.set_new(app_id, true)


func notify(text: String, is_error: bool = false) -> void:
	_notifier.notify(text, is_error)


func windows() -> WindowManager:
	return _windows


## Met en avant une seule appli sur le bureau (prologue), ou aucune avec un id vide.
func hint_app(app_id: StringName) -> void:
	for app: OsApp in OsApps.all():
		var icon: DesktopIcon = icons().icon_of(app.id)
		if icon != null:
			icon.set_hint(app.id == app_id)


func icons() -> DesktopIcons:
	return _icons


func taskbar() -> Taskbar:
	return _taskbar


func start_menu() -> StartMenu:
	return _start_menu


func notifier() -> OsNotifier:
	return _notifier


func _toggle_start_menu() -> void:
	_start_menu.toggle()


func _on_session_changed() -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	if _session == null or not _session.is_ready():
		return
	var company: Company = _session.company
	_taskbar.tray.set_company(company)
	var unlocked: Array[StringName] = AppUnlocks.unlocked(company)
	_icons.show_only(unlocked)
	_start_menu.show_only(unlocked)
	_icons.set_badge(OsApps.CLIENT_HUB, company.offers().size())
	_icons.set_badge(OsApps.MAIL, company.mailbox.unread_count())
	_windows.refresh_visible()


## En s'asseyant : un mot sur les offres qui attendent, s'il y en a.
func _greet() -> void:
	if _session == null or not _session.is_ready():
		return
	var offers: int = _session.company.offers().size()
	if offers > 0:
		notify("%d offre%s en attente dans ClientHub." % [offers, "s" if offers > 1 else ""])
