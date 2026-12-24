extends GutTest
## Défis de la semaine : tirage, prime en cas de réussite, défi « cap »,
## échec, roulement et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 4)
	_company.goals.enabled = false


func _force(id: StringName, day: int) -> ChallengeDef:
	var def: ChallengeDef = _data.challenges.find(id)
	var challenges: WeeklyChallenges = _company.challenges
	challenges.current = id
	challenges.start_day = day
	challenges.start_value = def.condition.measure(_company)
	challenges.target = def.target(_data.events.cash_scale(_company.tier.index))
	challenges.done = false
	return def


func _end(day: int) -> DayReport:
	var report: DayReport = DayReport.new()
	_company.challenges.end_day(_data.challenges, _company, day, 0, report)
	return report


func test_data_loads_the_challenges() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.challenges.size(), 8)
	assert_gte(_data.challenges.available(0, &"").size(), 4, "Assez de défis dès le garage.")


func test_a_challenge_starts_after_the_first_days() -> void:
	_end(0)
	assert_false(_company.challenges.active(), "Pas de défi le premier jour.")
	var report: DayReport = _end(_data.challenges.first_day - 1)
	assert_true(_company.challenges.active())
	assert_true(report.lines[0].begins_with("Nouveau défi de la semaine"), "Le bilan du jour annonce le défi.")
	assert_eq(_company.challenges.start_day, _data.challenges.first_day)
	assert_lte(_data.challenges.find(_company.challenges.current).min_tier, _company.tier.index)


func test_a_gain_challenge_pays_once_when_reached() -> void:
	var def: ChallengeDef = _force(&"influence", 10)
	var before: int = _company.ledger.balance_cents()
	_company.feed.published += 3
	var report: DayReport = _end(11)
	assert_true(_company.challenges.done)
	assert_eq(_company.challenges.completed, 1)
	assert_eq(_company.ledger.balance_cents() - before, WeeklyChallenges.reward_cents(def, _company))
	assert_eq(report.lines.size(), 1, "Une ligne pour la prime.")
	_end(12)
	assert_eq(_company.challenges.completed, 1, "Une seule prime par défi.")


func test_a_cap_challenge_is_judged_at_the_end_of_the_week() -> void:
	_force(&"no_outage", 10)
	_end(12)
	assert_false(_company.challenges.done, "Le défi sans panne se juge en fin de semaine.")
	_end(16)
	assert_eq(_company.challenges.completed, 1)
	assert_true(_company.challenges.active(), "Un nouveau défi suit.")
	assert_ne(_company.challenges.current, &"no_outage", "Pas deux fois le même d'affilée.")
	assert_eq(_company.challenges.start_day, 17)


func test_a_missed_challenge_counts_as_failed() -> void:
	_force(&"no_outage", 10)
	_company.stats.outages += 2
	var report: DayReport = _end(16)
	assert_eq(_company.challenges.completed, 0)
	assert_eq(_company.challenges.failed, 1)
	assert_true(report.lines[0].contains("raté"))


func test_no_challenge_in_sandbox() -> void:
	_company.sandbox = true
	_end(10)
	assert_false(_company.challenges.active())


func test_challenges_count_for_a_trophy_and_survive_a_save() -> void:
	_force(&"deliver", 10)
	_company.challenges.completed = 4
	_company.challenges.start_value -= 2.0
	_end(11)
	_company.check_achievements(11)
	assert_true(_company.achievements.is_unlocked(&"weekly_regular"))
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.challenges.current, &"deliver")
	assert_eq(restored.challenges.completed, 5)
	assert_true(restored.challenges.done)


func test_late_challenges_wait_for_the_right_tier() -> void:
	for def: ChallengeDef in _data.challenges.available(0, &""):
		assert_lte(def.min_tier, 0)
	assert_gt(_data.challenges.available(3, &"").size(), _data.challenges.available(0, &"").size(), "Plus de défis en fin de partie.")
	_force(&"influence", 10)
	_company.feed.published += 3
	_end(11)
	assert_eq(_company.challenges.last_win_day, 11)


func test_almost_stable_forgives_a_single_outage() -> void:
	_company.tier.index = 2
	_force(&"almost_stable", 10)
	_company.stats.outages += 1
	_end(16)
	assert_eq(_company.challenges.completed, 1, "Une panne, c'est encore « presque stable ».")
	_force(&"almost_stable", 17)
	_company.stats.outages += 2
	_end(23)
	assert_eq(_company.challenges.failed, 1, "Deux pannes, c'est trop.")
	for id: StringName in [&"compute_shopping", &"big_week", &"sales_rush", &"delivery_marathon", &"hype_storm"]:
		assert_not_null(_data.challenges.find(id), String(id))


func test_robot_and_gadget_challenges_wait_until_the_player_has_them() -> void:
	_company.tier.index = 2
	var ids: Array[StringName] = []
	for def: ChallengeDef in _data.challenges.available(2, &"", _company):
		ids.append(def.id)
	assert_false(ids.has(&"robot_rush"), "Pas de défi robots sans gamme RoboFab.")
	assert_false(ids.has(&"gadget_sale"), "Pas de défi gadgets sans gadget conçu.")
	assert_false(ids.has(&"wise_agents"), "Pas de défi agents sans agent.")
	_company.robots.built_total = 3
	var after: Array[StringName] = []
	for def: ChallengeDef in _data.challenges.available(2, &"", _company):
		after.append(def.id)
	assert_true(after.has(&"robot_rush"), "Le défi robots arrive une fois la première gamme lancée.")
	assert_true(_data.challenges.available(2, &"").size() > after.size(), "Sans entreprise, tous les défis du palier.")


func test_a_zero_cap_reads_as_zero_tolerated() -> void:
	var def: ChallengeDef = _force(&"no_runaway", 8)
	assert_eq(_company.challenges.progress_text(def, _company), "0 (zéro toléré)")
