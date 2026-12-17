class_name MarketCodec
extends RefCounted
## Marché (concurrents, actualités, palmarès) ⇄ dictionnaire de sauvegarde.


static func encode(market: Market) -> Dictionary:
	var rivals: Array[Dictionary] = []
	for npc: NpcCompany in market.rivals:
		var models: Array[Dictionary] = []
		for model: NpcModel in npc.models:
			models.append({"name": model.name, "day": model.released_day, "scores": SaveRead.scores_to_dict(model.scores)})
		rivals.append({"id": String(npc.def.id), "version": npc.version, "next_release_day": npc.next_release_day, "models": models})
	return {
		"rng": market.rng.to_dict(), "rivals": rivals, "news": market.news.duplicate(),
		"hall_of_fame": market.hall_of_fame.duplicate(), "last_season_lines": market.last_season_lines.duplicate(),
	}


## Repart du marché neuf de la partie, puis y recharge l'état sauvegardé.
static func decode_into(market: Market, data: Dictionary, competitors: CompetitorCatalog) -> void:
	market.rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	market.news = SaveRead.texts(data, "news")
	market.hall_of_fame = SaveRead.texts(data, "hall_of_fame")
	market.last_season_lines = SaveRead.texts(data, "last_season_lines")
	var rivals: Array[NpcCompany] = []
	for raw: Dictionary in SaveRead.dicts(data, "rivals"):
		var def: CompetitorDef = competitors.find(SaveRead.id(raw, "id"))
		if def == null:
			continue
		var npc: NpcCompany = NpcCompany.new(def)
		npc.version = SaveRead.int_of(raw, "version", 1)
		npc.next_release_day = SaveRead.int_of(raw, "next_release_day")
		for model: Dictionary in SaveRead.dicts(raw, "models"):
			npc.models.append(NpcModel.new(SaveRead.text(model, "name"), SaveRead.int_of(model, "day"), SaveRead.scores(model, "scores")))
		if not npc.models.is_empty():
			rivals.append(npc)
	if rivals.is_empty():
		return
	# Un concurrent ajouté par une mise à jour garde sa place, tout neuf.
	var loaded: Dictionary = {}
	for npc: NpcCompany in rivals:
		loaded[npc.def.id] = true
	for fresh: NpcCompany in market.rivals:
		if not loaded.has(fresh.def.id):
			rivals.append(fresh)
	market.rivals = rivals
