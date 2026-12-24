extends GutTest
## Objectifs de campagne : ordre, récompenses, mails et victoire.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 77)
	_company.open_first_day(0)


func test_campaign_is_valid_and_ends_with_victory() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gt(_data.goals.size(), 8)
	var last: GoalDef = _data.goals.at(_data.goals.size() - 1)
	assert_true(last.victory)
	assert_eq(last.condition.type, GoalCondition.LISTED_SEASON_RANK)
	assert_null(_data.goals.at(_data.goals.size()))


func test_signing_a_first_contract_pays_the_reward_and_sends_a_mail() -> void:
	var goal: GoalDef = _data.goals.at(0)
	assert_eq(_company.goals.current(_data.goals), goal)
	assert_eq(_company.check_goals(0, 10), [] as Array[GoalDef], "Rien de signé : rien à valider.")
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	assert_eq(_company.accept(_company.offers()[0].id, Company.HOME_DEPLOYMENT), "")
	var cash: int = _company.ledger.balance_cents()
	var mails: int = _company.mailbox.size()
	var done: Array[GoalDef] = _company.check_goals(0, 10)
	assert_eq(done.size(), 1)
	assert_eq(done[0].id, goal.id)
	assert_eq(_company.ledger.balance_cents(), cash + goal.reward_cash_cents)
	assert_eq(_company.mailbox.size(), mails + 1)
	assert_eq(_company.goals.completed, 1)


func test_goals_are_validated_in_order() -> void:
	_company.stats.days_played = 30
	assert_eq(_company.check_goals(0, 0).size(), 0, "Le premier objectif bloque les suivants.")
	_company.stats.contracts_signed = 1
	var done: Array[GoalDef] = _company.check_goals(0, 0)
	assert_eq(done.size(), 2, "Signer puis tenir une semaine, d'affilée.")
	assert_eq(_company.goals.current(_data.goals).id, &"complete_three")


func test_end_of_day_counts_days_and_reports_goals() -> void:
	_company.stats.contracts_signed = 1
	var report: DayReport = _company.end_day(0, 1440)
	assert_eq(_company.stats.days_played, 1)
	assert_eq(report.goals_completed.size(), 1)
	assert_string_contains("\n".join(report.lines), "Objectif atteint")


func test_best_season_rank_only_improves() -> void:
	var stats: CompanyStats = CompanyStats.new()
	stats.record_season_rank(0)
	assert_eq(stats.best_season_rank, 0)
	stats.record_season_rank(4)
	stats.record_season_rank(2)
	stats.record_season_rank(5)
	assert_eq(stats.best_season_rank, 2)


func test_finishing_the_last_goal_wins_the_game() -> void:
	_company.goals.completed = _data.goals.size() - 1
	_company.stats.best_season_rank = 1
	assert_eq(_company.check_goals(119, 0).size(), 0, "Une saison gagnée avant la Bourse ne suffit pas.")
	_company.stats.best_listed_season_rank = 1
	var done: Array[GoalDef] = _company.check_goals(120, 0)
	assert_eq(done.size(), 1)
	assert_true(done[0].victory)
	assert_true(_company.goals.won)
	assert_eq(_company.goals.won_day, 120)
	assert_null(_company.goals.current(_data.goals))
	assert_eq(_company.check_goals(121, 0).size(), 0, "On ne gagne qu'une fois.")


func test_progress_texts_are_readable() -> void:
	for goal: GoalDef in _data.goals.all():
		assert_false(goal.condition.progress_text(_company).is_empty(), String(goal.id))
		assert_false(goal.reward_text().is_empty())


func test_disabled_tracker_never_rewards() -> void:
	_company.goals.enabled = false
	_company.stats.contracts_signed = 5
	assert_eq(_company.check_goals(0, 0).size(), 0)


func test_the_listed_season_rank_counts_only_after_the_ipo() -> void:
	var stats: CompanyStats = CompanyStats.new()
	stats.record_season_rank(1, false)
	assert_eq(stats.best_season_rank, 1)
	assert_eq(stats.best_listed_season_rank, 0, "Pas encore en Bourse.")
	stats.record_season_rank(3, true)
	assert_eq(stats.best_listed_season_rank, 3)
	stats.record_season_rank(1, true)
	assert_eq(stats.best_listed_season_rank, 1)
	var restored: CompanyStats = CompanyStats.from_dict(stats.to_dict())
	assert_eq(restored.best_listed_season_rank, 1)


func test_listed_season_rank_reads_as_a_rank() -> void:
	var condition: GoalCondition = GoalCondition.new()
	condition.type = GoalCondition.LISTED_SEASON_RANK
	condition.value = 1
	var company: Company = Company.create(_data, 2)
	assert_string_contains(condition.progress_text(company), "Pas encore classé")
	company.stats.best_listed_season_rank = 2
	assert_eq(condition.progress_text(company), "Meilleur rang en fin de saison depuis la Bourse : 2e (il faut finir 1er)")
