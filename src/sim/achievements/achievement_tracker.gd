class_name AchievementTracker
extends RefCounted
## Trophées débloqués, avec le jour où chacun l'a été.

var unlocked: Dictionary[StringName, int] = {}


func is_unlocked(id: StringName) -> bool:
	return unlocked.has(id)


## Débloque les trophées dont la condition est remplie et les renvoie.
func check(company: Company, catalog: AchievementCatalog, day: int) -> Array[AchievementDef]:
	var fresh: Array[AchievementDef] = []
	for def: AchievementDef in catalog.all():
		if not unlocked.has(def.id) and def.condition.is_met(company):
			unlocked[def.id] = day
			fresh.append(def)
	return fresh


func to_dict() -> Dictionary:
	var days: Dictionary = {}
	for id: StringName in unlocked:
		days[String(id)] = unlocked[id]
	return {"unlocked": days}


func load_dict(data: Dictionary, catalog: AchievementCatalog) -> void:
	unlocked.clear()
	var raw: Dictionary = SaveRead.dict(data, "unlocked")
	for key: Variant in raw:
		var id: StringName = StringName(str(key))
		if catalog.find(id) != null:
			unlocked[id] = int(raw[key])
