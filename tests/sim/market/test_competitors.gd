extends GutTest
## Concurrents, classements et saisons.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 2024)


func test_three_competitors_with_a_score_on_every_bench() -> void:
	assert_eq(_data.competitors.size(), 3)
	for def: CompetitorDef in _data.competitors.all():
		for bench: BenchDef in _data.benches.all():
			assert_true(def.starting_scores.has(bench.id), "%s / %s" % [def.id, bench.id])
		assert_gt(def.announcement_lines.size(), 3)


func test_release_improves_scores_without_passing_the_ceiling() -> void:
	var rng: RngService = RngService.new(7)
	var npc: NpcCompany = NpcReleasePlan.start(_data.competitors.find(&"bench_maxxers"), rng)
	assert_eq(npc.models.size(), 1)
	var first_due: int = npc.next_release_day
	assert_between(first_due, npc.def.release_every_days.x, npc.def.release_every_days.y)
	var before: NpcModel = npc.latest()
	for i: int in 30:
		NpcReleasePlan.release(npc, _data.benches, first_due + i, rng)
	var after: NpcModel = npc.latest()
	assert_string_contains(after.name, npc.def.model_family)
	for bench: BenchDef in _data.benches.all():
		assert_gt(after.score(bench.id), before.score(bench.id))
		assert_true(after.score(bench.id) < bench.ceiling, "Personne n'atteint le plafond.")


func test_competitors_release_at_their_own_pace() -> void:
	for day: int in 120:
		_company.end_day(day, (day + 1) * 1440)
	var closedmind: NpcCompany = _company.market.find_rival(&"closedmind")
	var heavy: NpcCompany = _company.market.find_rival(&"poids_lourds")
	assert_gt(closedmind.models.size(), heavy.models.size(), "La hype sort plus souvent que les Poids Lourds.")
	assert_gt(heavy.models.size(), 1)
	assert_false(_company.market.news.is_empty())
	assert_true(_company.market.news.size() <= Market.MAX_NEWS)


func test_player_is_ranked_only_while_serving_a_model() -> void:
	var bench: BenchDef = _data.benches.find(&"mmlol")
	var entries: Array[LeaderboardEntry] = Leaderboard.for_bench(bench, _company.market.rivals, _company, _data)
	assert_eq(entries.size(), 3)
	assert_eq(Leaderboard.player_rank(entries), 0)
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	entries = Leaderboard.for_bench(bench, _company.market.rivals, _company, _data)
	assert_eq(entries.size(), 4)
	assert_gt(Leaderboard.player_rank(entries), 0)
	for i: int in entries.size() - 1:
		assert_true(entries[i].score >= entries[i + 1].score, "Classement trié.")


func test_composite_is_the_average_over_benches() -> void:
	var ranking: Array[LeaderboardEntry] = CompositeRanking.compute(_company.market.rivals, _company, _data)
	var closedmind: NpcModel = _company.market.find_rival(&"closedmind").latest()
	var expected: float = 0.0
	for bench: BenchDef in _data.benches.all():
		expected += closedmind.score(bench.id)
	expected /= _data.benches.size()
	for entry: LeaderboardEntry in ranking:
		if entry.company_name == "ClosedMind":
			assert_almost_eq(entry.score, expected, 0.001)


func test_season_math() -> void:
	var season: Season = Season.new(90)
	assert_eq(season.number(0), 1)
	assert_eq(season.number(90), 2)
	assert_eq(season.days_left(0), 90)
	assert_true(season.is_last_day(89))
	assert_false(season.is_last_day(90))


func test_winning_the_season_gives_reputation() -> void:
	for npc: NpcCompany in _company.market.rivals:
		for bench_id: StringName in npc.latest().scores:
			npc.latest().scores[bench_id] = 1.0
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	_company.events.enabled = false
	var before: float = _company.reputation.value()
	var last_day: int = _data.economy.season_days - 1
	var report: DayReport = _company.end_day(last_day, (last_day + 1) * 1440)
	assert_eq(report.season_rank, 1)
	assert_almost_eq(_company.reputation.value() - before, _data.economy.season_rewards[0], 0.01)
	assert_eq(_company.market.hall_of_fame.size(), 1)


func test_same_seed_same_market() -> void:
	var a: Company = Company.create(_data, 31)
	var b: Company = Company.create(_data, 31)
	for day: int in 60:
		a.end_day(day, (day + 1) * 1440)
		b.end_day(day, (day + 1) * 1440)
	assert_eq(a.market.news, b.market.news)
