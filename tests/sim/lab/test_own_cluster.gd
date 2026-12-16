extends GutTest
## Labo sur vos propres serveurs : grappe formée des serveurs achetés libres,
## sans loyer, en pause quand tous servent des contrats.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 2024)
	_company.goals.enabled = false
	_company.events.enabled = false
	_company.ledger.credit(50_000_000_00, &"test", "Héritage", 0)
	_company.tier.index = 3
	_company.open_first_day(0)


func _build_warehouse(servers: int, gpus: int) -> void:
	assert_eq(_company.buy_site(&"warehouse", 0), "")
	for i: int in servers:
		assert_eq(_company.build_server(&"warehouse", &"h110", gpus, 0, 0), "")


func _plan() -> TrainingPlan:
	var plan: TrainingPlan = TrainingPlan.new()
	plan.base_model_id = &"qwan_2_5_7b"
	plan.tokens_t = 0.05
	plan.cluster_id = OwnCluster.ID
	plan.focus_id = &"general"
	plan.recipe_id = &"web_filtered"
	return plan


func test_data_describes_the_own_cluster() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gt(_data.training.own_cluster.pf_days_per_tflops, 0.0)
	assert_false(_data.training.own_cluster.flavor_text.is_empty())


func test_without_bought_servers_the_lab_says_so() -> void:
	assert_null(_company.training_cluster(OwnCluster.ID))
	assert_string_contains(_company.lab.check(_plan(), _company), "serveur")


func test_every_free_server_joins_the_cluster() -> void:
	_build_warehouse(3, 8)
	var cluster: TrainingCluster = _company.training_cluster(OwnCluster.ID)
	var gpu: GpuSpec = _data.gpus.find(&"h110")
	assert_not_null(cluster)
	assert_almost_eq(cluster.memory_gb, 3 * 8 * gpu.vram_gb, 0.01)
	assert_almost_eq(cluster.pf_days_per_day, 3 * 8 * gpu.fp16_tflops * _data.training.own_cluster.pf_days_per_tflops, 0.01)
	assert_eq(cluster.cents_per_day(), 0, "L'électricité est déjà payée avec le matériel.")
	assert_string_contains(cluster.name, "3 serveurs")


func test_a_server_with_a_contract_leaves_the_cluster() -> void:
	_build_warehouse(2, 1)
	var busy: Deployment = _company.bought_servers()[0]
	assert_eq(_company.accept(_company.offers()[0].id, busy.id), "")
	assert_eq(OwnCluster.free_servers(_company).size(), 1)
	assert_false(OwnCluster.free_servers(_company).has(busy))


func test_training_on_own_servers_pays_only_the_data() -> void:
	_build_warehouse(2, 1)
	var plan: TrainingPlan = _plan()
	assert_eq(_company.lab.check(plan, _company), "")
	assert_eq(_company.lab.start(plan, _company, 0, 0), "")
	for day: int in 60:
		_company.end_day(day, (day + 1) * 1440)
		if not _company.lab.is_busy():
			break
	assert_false(_company.lab.is_busy())
	assert_eq(_company.lab.models.size(), 1)
	assert_eq(_company.ledger.total_for(&"training", 0, 1_000_000), -plan.data_cost_cents(_data.training))


func test_the_lab_pauses_when_every_server_is_busy() -> void:
	_build_warehouse(1, 1)
	assert_eq(_company.lab.start(_plan(), _company, 0, 0), "")
	assert_eq(_company.accept(_company.offers()[0].id, _company.bought_servers()[0].id), "")
	var report: DayReport = _company.end_day(0, 1440)
	assert_true(_company.lab.is_busy())
	assert_almost_eq(_company.lab.run.progress_pf_days, 0.0, 0.0001)
	assert_true(report.lines.any(func(line: String) -> bool: return line.contains("En pause")))
