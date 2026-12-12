class_name NpcReleasePlan
extends RefCounted
## Rythme de sortie d'un concurrent, selon sa personnalité : quand il sort un
## modèle, comment il s'appelle, de combien il progresse et ce qu'il en dit.

## Points gardés sous le plafond de chaque bench : personne n'atteint 100 %.
const CEILING_MARGIN: float = 0.5


## Concurrent en début de partie, avec son modèle de départ.
static func start(def: CompetitorDef, rng: RngService) -> NpcCompany:
	var npc: NpcCompany = NpcCompany.new(def)
	npc.models.append(NpcModel.new(_name(def, npc.version, rng), 0, def.starting_scores.duplicate()))
	npc.next_release_day = rng.next_int_range(def.release_every_days.x, def.release_every_days.y)
	return npc


static func is_due(npc: NpcCompany, day: int) -> bool:
	return day >= npc.next_release_day


## Sort le prochain modèle et planifie le suivant.
static func release(npc: NpcCompany, benches: BenchCatalog, day: int, rng: RngService) -> NpcModel:
	npc.version += 1
	var previous: NpcModel = npc.latest()
	var scores: Dictionary[StringName, float] = {}
	for bench: BenchDef in benches.all():
		var gain: float = rng.next_float_range(npc.def.score_gain.x, npc.def.score_gain.y)
		scores[bench.id] = minf(previous.score(bench.id) + gain, bench.ceiling - CEILING_MARGIN)
	var model: NpcModel = NpcModel.new(_name(npc.def, npc.version, rng), day, scores)
	npc.models.append(model)
	npc.next_release_day = day + rng.next_int_range(npc.def.release_every_days.x, npc.def.release_every_days.y)
	return model


static func announcement(npc: NpcCompany, model: NpcModel, rng: RngService) -> String:
	return Provider.pick_line(npc.def.announcement_lines, rng).replace("{model}", model.name)


static func _name(def: CompetitorDef, version: int, rng: RngService) -> String:
	return "%s-%d %s" % [def.model_family, version, Provider.pick_line(def.model_suffixes, rng)]
