extends GutTest
## Labo d'entraînement : devis, déroulé, sortie du modèle, triche et classements.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 404)
	_company.goals.enabled = false
	_company.events.enabled = false
	_company.ledger.credit(1_000_000_00, &"test", "Mécène", 0)


func _plan(base: StringName, tokens: float, cluster: StringName = &"alibubba_used",
		focus: StringName = &"general", recipe: StringName = &"web_filtered") -> TrainingPlan:
	var plan: TrainingPlan = TrainingPlan.new()
	plan.base_model_id = base
	plan.tokens_t = tokens
	plan.cluster_id = cluster
	plan.focus_id = focus
	plan.recipe_id = recipe
	return plan


## Fait tourner les journées jusqu'à la sortie du modèle (ou 200 jours).
func _train(plan: TrainingPlan) -> ModelSpec:
	assert_eq(_company.lab.start(plan, _company, 0, 0), "")
	for day: int in 200:
		_company.end_day(day, (day + 1) * 1440)
		if not _company.lab.is_busy():
			break
	return _company.lab.models.back() if not _company.lab.models.is_empty() else null


func test_training_settings_load() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	assert_gt(_data.training.clusters.size(), 3)
	assert_not_null(_data.training.find_recipe(&"curated"))
	assert_not_null(_data.training.find_focus(&"math"))
	assert_eq(_data.training.clusters[0].min_tier, 0)


func test_compute_follows_six_n_d() -> void:
	var qwan: ModelSpec = _data.models.find(&"qwan_2_5_7b")
	var plan: TrainingPlan = _plan(&"qwan_2_5_7b", 0.05)
	var expected: float = 6.0 * qwan.active_params_b * 1e9 * 0.05e12 / TrainingPlan.FLOP_PER_PF_DAY
	assert_almost_eq(plan.compute_pf_days(qwan), expected, 0.001)
	var cluster: TrainingCluster = _data.training.find_cluster(&"alibubba_used")
	assert_eq(plan.days(_data.training, qwan), ceili(expected / cluster.pf_days_per_day))
	assert_eq(plan.total_cost_cents(_data.training, qwan),
			plan.data_cost_cents(_data.training) + cluster.cents_per_day() * plan.days(_data.training, qwan))


func test_fine_tune_ships_a_model_that_can_be_deployed_and_ranked() -> void:
	var balance: int = _company.ledger.balance_cents()
	var model: ModelSpec = _train(_plan(&"qwan_2_5_7b", 0.2, &"alibubba_used", &"math", &"curated"))
	assert_not_null(model)
	assert_eq(_company.stats.trained_models, 1)
	assert_lt(_company.ledger.balance_cents(), balance, "Les données et la grappe sont payées.")
	assert_string_contains(model.name, "Overfit-1")
	assert_false(model.open_weights)
	assert_eq(_company.find_model(model.id), model)
	assert_true(_company.all_models().has(model))
	var full: Quantization = _data.quantizations.find(&"fp16")
	var math: BenchDef = _data.benches.find(&"gsm8kilo")
	var qwan: ModelSpec = _data.models.find(&"qwan_2_5_7b")
	assert_gt(BenchScore.expected(model, full, math, _data.scaling), BenchScore.expected(qwan, full, math, _data.scaling) + 1.0,
			"La spécialité maths se voit.")
	var entries: Array[LeaderboardEntry] = Leaderboard.for_bench(math, _company.market.rivals, _company, _data)
	assert_gt(Leaderboard.player_rank(entries), 0, "Un modèle maison est classé même sans être servi.")
	assert_eq(_company.deploy(Company.HOME_DEPLOYMENT, model.id, &"q4"), "")


func test_lab_mail_and_news_announce_the_release() -> void:
	var mails: int = _company.mailbox.size()
	var model: ModelSpec = _train(_plan(&"qwan_2_5_7b", 0.01))
	assert_not_null(model)
	assert_gt(_company.mailbox.size(), mails)
	var found: bool = false
	for line: String in _company.market.news:
		found = found or line.contains(model.name)
	assert_true(found, "La sortie fait l'actualité.")


func test_check_refuses_locked_too_long_or_unaffordable_projects() -> void:
	var locked: TrainingPlan = _plan(&"qwan_2_5_7b", 0.05, &"groquette_colossus")
	assert_string_contains(_company.lab.check(locked, _company), "réservée")
	var slow: TrainingPlan = _plan(&"", 30.0)
	slow.params_b = 14.0
	assert_string_contains(_company.lab.check(slow, _company), "jours")
	var huge: TrainingPlan = _plan(&"kimmy_k2", 0.01)
	assert_string_contains(_company.lab.check(huge, _company), "Trop gros")
	assert_almost_eq(huge.memory_gb(_data.training, _data.models.find(&"kimmy_k2")),
			_data.models.find(&"kimmy_k2").params_b * _data.training.fine_tune_gb_per_b, 0.01)
	var poor: Company = Company.create(_data, 1)
	var pricey: TrainingPlan = _plan(&"qwan_2_5_7b", 3.0, &"alibubba_used", &"general", &"synthetic")
	assert_string_contains(poor.lab.check(pricey, poor), "Trésorerie")
	assert_eq(_company.lab.start(_plan(&"qwan_2_5_7b", 0.05), _company, 0, 0), "")
	assert_string_contains(_company.lab.check(_plan(&"qwan_2_5_7b", 0.05), _company), "déjà")
	assert_eq(_company.lab.cancel(), "")
	assert_false(_company.lab.is_busy())


func test_scratch_model_follows_the_scaling_law() -> void:
	var plan: TrainingPlan = _plan(&"", 0.2)
	plan.params_b = 3.0
	var model: ModelSpec = LabModelFactory.build(plan, null, &"x", "X", _data, false)
	assert_eq(model.params_b, 3.0)
	assert_eq(model.training_tokens_t, 0.2)
	assert_almost_eq(model.data_quality, 1.0, 0.0001)
	assert_false(model.is_moe())
	var bigger: TrainingPlan = _plan(&"", 8.0)
	bigger.params_b = 70.0
	var big: ModelSpec = LabModelFactory.build(bigger, null, &"y", "Y", _data, false)
	assert_lt(ModelQuality.base_loss(big, _data.scaling), ModelQuality.base_loss(model, _data.scaling))


func test_focus_bonus_is_capped_across_fine_tunes() -> void:
	var base: ModelSpec = _data.models.find(&"qwan_2_5_7b")
	var small: TrainingPlan = _plan(&"qwan_2_5_7b", 0.01, &"alibubba_used", &"code")
	var tuned: ModelSpec = LabModelFactory.build(small, base, &"x", "X", _data, false)
	assert_almost_eq(tuned.skill_bonus(&"code") - base.skill_bonus(&"code"), LabModelFactory.focus_gain(small, _data.training), 0.0001)
	assert_lt(LabModelFactory.focus_gain(small, _data.training), 0.005, "Quelques milliards de tokens ne changent pas grand-chose.")
	assert_eq(ModelQuality.base_loss(tuned, _data.scaling), ModelQuality.base_loss(base, _data.scaling),
			"Le fine-tuning ne refait pas le pré-entraînement.")
	var big: TrainingPlan = _plan(&"qwan_2_5_7b", 3.0, &"alibubba_used", &"code", &"curated")
	var model: ModelSpec = base
	for i: int in 3:
		model = LabModelFactory.build(big, model, &"x", "X", _data, false)
	assert_almost_eq(model.skill_bonus(&"code"), maxf(base.skill_bonus(&"code"), _data.training.max_skill_bonus), 0.0001)


func test_cheating_is_either_caught_or_kept() -> void:
	var settings: TrainingSettings = _data.training
	var chance: float = settings.contamination_scandal_chance
	var plan: TrainingPlan = _plan(&"qwan_2_5_7b", 0.01)
	plan.contaminate = true
	settings.contamination_scandal_chance = 1.0
	var reputation: float = _company.reputation.value()
	var caught: ModelSpec = _train(plan)
	assert_lt(_company.reputation.value(), reputation, "Le scandale coûte de la réputation.")
	var honest: ModelSpec = LabModelFactory.build(plan, _data.models.find(&"qwan_2_5_7b"), &"h", "H", _data, false)
	assert_almost_eq(caught.skill_bonus(&"knowledge"), honest.skill_bonus(&"knowledge"), 0.0001, "Les juges retirent le bonus.")
	settings.contamination_scandal_chance = 0.0
	var clean_plan: TrainingPlan = _plan(&"qwan_2_5_7b", 0.01)
	clean_plan.contaminate = true
	var kept: ModelSpec = _train(clean_plan)
	settings.contamination_scandal_chance = chance
	assert_almost_eq(kept.skill_bonus(&"knowledge"), honest.skill_bonus(&"knowledge") + settings.contamination_bonus, 0.0001)


func test_rivals_slow_down_near_the_ceiling() -> void:
	var bench: BenchDef = _data.benches.find(&"mmlol")
	var low_gain: float = NpcReleasePlan.improved(50.0, 0.06, bench) - 50.0
	var high_gain: float = NpcReleasePlan.improved(90.0, 0.06, bench) - 90.0
	assert_gt(low_gain, 0.0)
	assert_gt(high_gain, 0.0)
	assert_gt(low_gain, high_gain * 3.0, "Les derniers points sont les plus durs.")


func test_the_lab_pauses_instead_of_digging_into_debt() -> void:
	assert_eq(_company.lab.start(_plan(&"qwan_2_5_7b", 0.05), _company, 0, 0), "")
	_company.ledger.debit(_company.ledger.balance_cents(), &"test", "Tout dépensé", 0)
	var report: DayReport = DayReport.new()
	_company.lab.advance(_company, 0, 1440, report)
	assert_eq(_company.ledger.balance_cents(), 0, "La grappe n'est pas payée à crédit.")
	assert_almost_eq(_company.lab.run.progress_pf_days, 0.0, 0.0001)
	assert_string_contains("\n".join(report.lines), "pause")
