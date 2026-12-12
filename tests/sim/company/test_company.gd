extends GutTest
## Critère du M2 : un contrat est tenu ou non selon les métriques simulées, et
## la rémunération, les pénalités, les charges et la réputation suivent.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 1234)
	_company.goals.enabled = false


func _offer(min_score: float, concurrent: int = 1) -> Contract:
	var contract: Contract = ContractGenerator.generate(_data.clients.find(&"student"), 999, 0, RngService.new(5))
	contract.workload = Workload.new(concurrent, 400, 300)
	contract.min_stream_tps = 8.0
	contract.max_response_s = 60.0
	contract.bench_id = &"mmlol"
	contract.min_score = min_score
	contract.daily_pay_cents = 2_000
	contract.penalty_cents = 1_000
	contract.duration_days = 2
	contract.offer_expires_day = 5
	_company._contracts.append(contract)
	return contract


func test_starts_with_cash_reputation_and_the_garage_pc() -> void:
	assert_eq(_company.ledger.balance_cents(), _data.economy.starting_cash_cents)
	assert_eq(_company.reputation.value(), _data.economy.starting_reputation)
	var home: Deployment = _company.find_deployment(Company.HOME_DEPLOYMENT)
	assert_eq(home.gpu.id, &"radeom_rx_6600")
	assert_false(home.is_serving())


func test_first_day_brings_offers_from_accessible_clients() -> void:
	assert_gt(_company.open_first_day(0), 0)
	for contract: Contract in _company.offers():
		assert_true(_data.clients.find(contract.client_id).is_available_at(_company.reputation.value()))


func test_met_contract_pays_and_builds_reputation() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var contract: Contract = _offer(40.0)
	assert_eq(_company.accept(contract.id, Company.HOME_DEPLOYMENT), "")
	var balance: int = _company.ledger.balance_cents()
	var report: DayReport = _company.end_day(0, 1440)
	assert_true(contract.last_result.ok, contract.last_result.summary())
	assert_eq(report.income_cents, 2_000)
	assert_eq(report.expenses_cents, _company.daily_costs_cents())
	assert_eq(_company.ledger.balance_cents(), balance + 2_000 - _company.daily_costs_cents())
	assert_gt(report.reputation_delta, 0.0)


func test_missed_sla_costs_a_penalty_and_reputation() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"gemmo_2_2b", &"q4")
	var contract: Contract = _offer(90.0)
	_company.accept(contract.id, Company.HOME_DEPLOYMENT)
	var report: DayReport = _company.end_day(0, 1440)
	assert_false(contract.last_result.ok)
	assert_eq(contract.days_failed, 1)
	assert_eq(report.income_cents, 0)
	assert_eq(report.expenses_cents, 1_000 + _company.daily_costs_cents())
	assert_lt(report.reputation_delta, 0.0)


func test_contract_completes_after_its_duration() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var contract: Contract = _offer(40.0)
	_company.accept(contract.id, Company.HOME_DEPLOYMENT)
	_company.end_day(0, 1440)
	assert_true(contract.is_active())
	_company.end_day(1, 2880)
	assert_eq(contract.status, Contract.Status.COMPLETED)


func test_contracts_share_the_machine() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	# 15 requêtes restent sous le plafond de calcul de la RX 6600 ; 30 le dépassent.
	var first: Contract = _offer(0.0, 15)
	var alone: float = _company.predict(first, Company.HOME_DEPLOYMENT).estimate.stream_tokens_per_s
	_company.accept(first.id, Company.HOME_DEPLOYMENT)
	var second: Contract = _offer(0.0, 15)
	second.id = 1000
	var shared: float = _company.predict(second, Company.HOME_DEPLOYMENT).estimate.stream_tokens_per_s
	assert_eq(_company.concurrent_on(Company.HOME_DEPLOYMENT), 15)
	assert_lt(shared, alone, "Deux contrats sur la même machine se partagent le débit.")


func test_cancel_charges_penalty_days_and_reputation() -> void:
	var contract: Contract = _offer(0.0)
	_company.accept(contract.id, Company.HOME_DEPLOYMENT)
	var balance: int = _company.ledger.balance_cents()
	var reputation: float = _company.reputation.value()
	assert_eq(_company.cancel(contract.id, 100), "")
	assert_eq(contract.status, Contract.Status.CANCELLED)
	assert_eq(_company.ledger.balance_cents(), balance - 2_000 * _data.economy.cancellation_penalty_days)
	assert_lt(_company.reputation.value(), reputation)


func test_offers_expire() -> void:
	var contract: Contract = _offer(0.0)
	contract.offer_expires_day = 0
	_company.end_day(0, 1440)
	assert_eq(contract.status, Contract.Status.EXPIRED)
	assert_eq(_company.accept(contract.id, Company.HOME_DEPLOYMENT), "Cette offre n'est plus disponible.")


func test_open_offers_are_capped() -> void:
	for day: int in 30:
		_company.end_day(day, (day + 1) * 1440)
		assert_lte(_company.offers().size(), _data.economy.max_open_offers)


func test_same_seed_same_offers() -> void:
	var other: Company = Company.create(_data, 1234)
	_company.open_first_day(0)
	other.open_first_day(0)
	assert_eq(_company.offers().size(), other.offers().size())
	for i: int in _company.offers().size():
		assert_eq(_company.offers()[i].client_name, other.offers()[i].client_name)
		assert_eq(_company.offers()[i].daily_pay_cents, other.offers()[i].daily_pay_cents)


func test_day_report_headline_counts_contracts() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	_company.accept(_offer(40.0).id, Company.HOME_DEPLOYMENT)
	var report: DayReport = _company.end_day(0, 1440)
	assert_eq(report.contracts_met, 1)
	assert_string_contains(report.headline(), "1 SLA tenu, 0 raté")


func test_a_heavy_offer_would_break_the_contracts_already_running() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var running: Contract = _offer(40.0)
	assert_eq(_company.accept(running.id, Company.HOME_DEPLOYMENT), "")
	assert_true(_company.predict(running, Company.HOME_DEPLOYMENT).ok)
	var light: Contract = _offer(40.0)
	light.id = 1001
	assert_eq(_company.would_break(light, Company.HOME_DEPLOYMENT), [] as Array[Contract])
	var heavy: Contract = _offer(40.0)
	heavy.id = 1002
	heavy.workload = Workload.new(64, 4000, 300)
	assert_eq(_company.would_break(heavy, Company.HOME_DEPLOYMENT), [running] as Array[Contract])


func test_contracts_on_one_machine_share_the_kv_cache() -> void:
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var first: Contract = _offer(40.0)
	_company.accept(first.id, Company.HOME_DEPLOYMENT)
	var alone: float = _company.predict(first, Company.HOME_DEPLOYMENT).estimate.vram_required_gb
	var second: Contract = _offer(40.0)
	second.id = 1000
	second.workload = Workload.new(2, 3000, 500)
	_company.accept(second.id, Company.HOME_DEPLOYMENT)
	var shared: float = _company.predict(first, Company.HOME_DEPLOYMENT).estimate.vram_required_gb
	assert_gt(shared, alone, "Le contexte du second contrat occupe aussi la mémoire.")
	assert_almost_eq(shared, _company.predict(second, Company.HOME_DEPLOYMENT).estimate.vram_required_gb, 0.0001,
			"Tous les contrats d'une machine voient la même mémoire.")
