class_name LevelArrivals
extends RefCounted
## Annonce les niveaux atteints pendant la partie : le grand écran
## « Niveau supérieur ! » (`LevelUpCard`), une notification dans le HUD, et
## l'étiquette « NOUVEAU » sur chaque appli arrivée sur le PC, jusqu'à sa
## première ouverture.

var _session: GameSession
var _hud: GameHud
var _computer: ComputerOverlay
var _card: LevelUpCard
var _levels: LevelWatcher = LevelWatcher.new()
var _apps: AppUnlockWatcher = AppUnlockWatcher.new()


static func connect_to(session: GameSession, hud: GameHud, computer: ComputerOverlay, card: LevelUpCard) -> LevelArrivals:
	var arrivals: LevelArrivals = LevelArrivals.new()
	arrivals._session = session
	arrivals._hud = hud
	arrivals._computer = computer
	arrivals._card = card
	session.changed.connect(arrivals.check)
	session.loaded.connect(arrivals.check)
	arrivals.check()
	return arrivals


func check() -> void:
	if _session == null or not _session.is_ready():
		return
	var company: Company = _session.company
	var reached: Array[int] = _levels.poll(company)
	for app_id: StringName in _apps.poll(company):
		_computer.mark_new(app_id)
	if reached.is_empty():
		return
	var top: int = reached[reached.size() - 1]
	var line: String = line_for(company.data.levels, top)
	_hud.show_toast(line)
	if _computer.visible:
		_computer.notify(line)
	_card.show_level(company.data.levels, reached[0], top)


static func line_for(catalog: LevelCatalog, number: int) -> String:
	var def: LevelDef = catalog.at(number)
	if def.unlocks.is_empty():
		return "Niveau %d : %s." % [number, def.title]
	return "Niveau %d : %s. Nouveau : %s." % [number, def.title, LevelFeatures.names(def.unlocks)]
