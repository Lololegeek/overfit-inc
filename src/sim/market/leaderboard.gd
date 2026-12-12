class_name Leaderboard
extends RefCounted
## Classement d'un bench : le meilleur modèle de chaque entreprise, du meilleur
## score au moins bon. Le joueur y figure avec le meilleur modèle qu'il sert.

const PLAYER_NAME: String = "Overfit Inc. (vous)"


static func for_bench(bench: BenchDef, rivals: Array[NpcCompany], company: Company, data: GameData) -> Array[LeaderboardEntry]:
	var entries: Array[LeaderboardEntry] = []
	for npc: NpcCompany in rivals:
		var model: NpcModel = npc.latest()
		entries.append(LeaderboardEntry.new(npc.def.name, model.name, model.score(bench.id)))
	var player: LeaderboardEntry = player_entry(bench, company, data)
	if player != null:
		entries.append(player)
	LeaderboardEntry.sort_descending(entries)
	return entries


## Meilleur modèle du joueur sur ce bench (servi, ou sorti du labo et évalué
## en précision complète), ou null s'il n'a rien.
static func player_entry(bench: BenchDef, company: Company, data: GameData) -> LeaderboardEntry:
	var best: LeaderboardEntry = null
	for deployment: Deployment in company.deployments():
		if not deployment.is_serving():
			continue
		var model: ModelSpec = company.find_model(deployment.model_id)
		var quant: Quantization = data.quantizations.find(deployment.quant_id)
		if model == null or quant == null:
			continue
		var score: float = BenchScore.expected(model, quant, bench, data.scaling)
		if best == null or score > best.score:
			best = LeaderboardEntry.new(PLAYER_NAME, "%s %s" % [model.name, quant.label], score, true)
	var full: Quantization = data.quantizations.find(&"fp16")
	for model: ModelSpec in company.lab.models:
		var lab_score: float = BenchScore.expected(model, full, bench, data.scaling)
		if best == null or lab_score > best.score:
			best = LeaderboardEntry.new(PLAYER_NAME, "%s (labo)" % model.name, lab_score, true)
	return best


## Rang du joueur (1 = premier), ou 0 s'il n'est pas classé.
static func player_rank(entries: Array[LeaderboardEntry]) -> int:
	for i: int in entries.size():
		if entries[i].is_player:
			return i + 1
	return 0
