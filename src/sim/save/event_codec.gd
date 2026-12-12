class_name EventCodec
extends RefCounted
## Événements en cours et historique ⇄ dictionnaire de sauvegarde.


static func encode(director: EventDirector) -> Dictionary:
	var effects: Array[Dictionary] = []
	for item: ActiveEffect in director.effects:
		effects.append({"event_id": String(item.event_id), "first_day": item.first_day, "last_day": item.last_day})
	return {"rng": director.rng.to_dict(), "enabled": director.enabled, "effects": effects, "history": director.history.duplicate()}


static func decode_into(director: EventDirector, data: Dictionary, events: EventCatalog) -> void:
	director.rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	director.enabled = SaveRead.bool_of(data, "enabled", true)
	director.history = SaveRead.texts(data, "history")
	director.effects.clear()
	for raw: Dictionary in SaveRead.dicts(data, "effects"):
		var def: EventDef = events.find(SaveRead.id(raw, "event_id"))
		if def == null:
			continue
		var item: ActiveEffect = ActiveEffect.new(def, 0)
		item.first_day = SaveRead.int_of(raw, "first_day")
		item.last_day = SaveRead.int_of(raw, "last_day")
		director.effects.append(item)
