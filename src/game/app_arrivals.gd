class_name AppArrivals
extends RefCounted
## Annonce les applis qui arrivent sur le PC pendant la partie : une
## notification dans le HUD (et sur le PC si on y est assis) et l'étiquette
## « NOUVEAU » sur l'icône jusqu'à la première ouverture.

var _session: GameSession
var _hud: GameHud
var _computer: ComputerOverlay
var _watcher: AppUnlockWatcher = AppUnlockWatcher.new()


static func connect_to(session: GameSession, hud: GameHud, computer: ComputerOverlay) -> AppArrivals:
	var arrivals: AppArrivals = AppArrivals.new()
	arrivals._session = session
	arrivals._hud = hud
	arrivals._computer = computer
	session.changed.connect(arrivals.check)
	arrivals.check()
	return arrivals


func check() -> void:
	if _session == null or not _session.is_ready():
		return
	for app_id: StringName in _watcher.poll(_session.company):
		var app: OsApp = OsApps.find(app_id)
		var line: String = line_for(app)
		_hud.show_toast(line)
		_computer.mark_new(app_id)
		if _computer.visible:
			_computer.notify(line)


static func line_for(app: OsApp) -> String:
	return "Nouvelle appli sur le PC : %s. %s." % [app.title, app.subtitle]
