class_name CompositeRanking
extends RefCounted
## Classement composite : moyenne des scores de chaque entreprise sur tous les
## benchs. C'est lui qui décide du podium de la saison.


static func compute(rivals: Array[NpcCompany], company: Company, data: GameData) -> Array[LeaderboardEntry]:
	var totals: Dictionary[String, float] = {}
	var models: Dictionary[String, String] = {}
	var player_benches: int = 0
	for bench: BenchDef in data.benches.all():
		for entry: LeaderboardEntry in Leaderboard.for_bench(bench, rivals, company, data):
			totals[entry.company_name] = totals.get(entry.company_name, 0.0) + entry.score
			models[entry.company_name] = entry.model_name
			if entry.is_player:
				player_benches += 1
	var count: float = maxf(1.0, float(data.benches.size()))
	var entries: Array[LeaderboardEntry] = []
	for company_name: String in totals:
		var is_player: bool = company_name == Leaderboard.PLAYER_NAME
		var model_name: String = "meilleur modèle par bench" if is_player and player_benches > 0 else models[company_name]
		entries.append(LeaderboardEntry.new(company_name, model_name, totals[company_name] / count, is_player))
	LeaderboardEntry.sort_descending(entries)
	return entries
