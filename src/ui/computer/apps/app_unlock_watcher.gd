class_name AppUnlockWatcher
extends RefCounted
## Repère les applis qui viennent d'arriver sur le bureau pendant la partie.
## Une nouvelle partie, une partie chargée ou le mode Sandbox repartent de ce
## qui est déjà là, sans rien annoncer.

var _company: Company = null
var _known: Dictionary[StringName, bool] = {}


## Applis débloquées depuis le dernier appel (vide au premier appel pour une
## partie donnée).
func poll(company: Company) -> Array[StringName]:
	var fresh: Array[StringName] = []
	if company == null:
		return fresh
	var now: Array[StringName] = AppUnlocks.unlocked(company)
	var silent: bool = company != _company or company.sandbox or not company.goals.enabled
	_company = company
	if silent:
		_known.clear()
	for app_id: StringName in now:
		if not _known.has(app_id):
			_known[app_id] = true
			if not silent:
				fresh.append(app_id)
	return fresh
