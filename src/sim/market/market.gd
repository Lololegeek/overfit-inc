class_name Market
extends RefCounted
## Le marché des modèles : les concurrents, leurs sorties, les actualités et
## le palmarès de chaque saison. Le marché a son propre RNG pour ne pas changer
## les contrats tirés par l'entreprise.

const SEED_SALT: int = 0x5EA5
const MAX_NEWS: int = 20

var rivals: Array[NpcCompany] = []
var season: Season
var rng: RngService
## Dernières actualités, la plus récente en premier.
var news: Array[String] = []
## Palmarès des saisons passées : une ligne par saison.
var hall_of_fame: Array[String] = []
## Lignes du dernier palmarès, pour le courrier du comité.
var last_season_lines: Array[String] = []


static func create(data: GameData, seed_value: int) -> Market:
	var market: Market = Market.new()
	market.rng = RngService.new(seed_value ^ SEED_SALT)
	market.season = Season.new(data.economy.season_days)
	for def: CompetitorDef in data.competitors.all():
		market.rivals.append(NpcReleasePlan.start(def, market.rng))
	return market


func find_rival(id: StringName) -> NpcCompany:
	for npc: NpcCompany in rivals:
		if npc.def.id == id:
			return npc
	return null


## Fin de journée : sorties des concurrents, puis palmarès si la saison se termine.
func end_day(company: Company, data: GameData, day: int, report: DayReport) -> void:
	for npc: NpcCompany in rivals:
		if not NpcReleasePlan.is_due(npc, day + 1):
			continue
		var model: NpcModel = NpcReleasePlan.release(npc, data.benches, day + 1, rng, data.economy.rival_logit_per_point)
		var line: String = NpcReleasePlan.announcement(npc, model, rng)
		report.releases += 1
		report.lines.append(line)
		add_news("Jour %d · %s" % [day + 2, line])
	_roll_drama(data.economy.drama_chance_per_day, day, report)
	if season.is_last_day(day):
		_close_season(company, data, day, report)


## Une polémique au hasard chez un concurrent, pour l'actualité.
func _roll_drama(chance: float, day: int, report: DayReport) -> void:
	if rivals.is_empty() or not rng.chance(chance):
		return
	var npc: NpcCompany = rivals[rng.next_int_range(0, rivals.size() - 1)]
	if npc.def.drama_lines.is_empty():
		return
	var line: String = Provider.pick_line(npc.def.drama_lines, rng)
	report.lines.append(line)
	add_news("Jour %d · %s" % [day + 2, line])


func _close_season(company: Company, data: GameData, day: int, report: DayReport) -> void:
	var ranking: Array[LeaderboardEntry] = CompositeRanking.compute(rivals, company, data)
	var rank: int = Leaderboard.player_rank(ranking)
	var winner: LeaderboardEntry = ranking[0]
	var number: int = season.number(day)
	report.season_rank = rank
	var first_line: int = report.lines.size()
	var line: String = "Fin de la saison %d : %s gagne le classement composite (%.1f)." % [number, winner.company_name, winner.score]
	if winner.is_player:
		line = "Fin de la saison %d : Overfit Inc. est première au classement composite (%.1f) ! Le garage n'en revient pas." % [number, winner.score]
	report.lines.append(line)
	hall_of_fame.append(line)
	add_news("Jour %d · %s" % [day + 1, line])
	if rank >= 1 and rank <= data.economy.season_rewards.size():
		var gained: float = company.reputation.change(data.economy.season_rewards[rank - 1])
		report.lines.append("Podium de la saison (%de) : +%.1f de réputation." % [rank, gained])
	elif rank == 0:
		report.lines.append("Overfit Inc. n'était pas classée : aucun modèle ne tournait. Les juges ne notent pas les GPU éteints.")
	last_season_lines = report.lines.slice(first_line)


func add_news(line: String) -> void:
	news.push_front(line)
	if news.size() > MAX_NEWS:
		news.resize(MAX_NEWS)
