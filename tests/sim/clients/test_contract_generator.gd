extends GutTest

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_generated_offer_stays_within_client_ranges() -> void:
	var client: ClientProfile = _data.clients.find(&"startup")
	var rng: RngService = RngService.new(42)
	for i: int in 50:
		var contract: Contract = ContractGenerator.generate(client, i, 3, rng)
		assert_between(float(contract.workload.concurrent_requests), client.concurrent.x, client.concurrent.y)
		assert_between(contract.min_stream_tps, client.min_stream_tps.x, client.min_stream_tps.y)
		assert_between(contract.max_response_s, client.max_response_s.x, client.max_response_s.y)
		assert_between(contract.min_score, client.min_score.x, client.min_score.y)
		assert_between(contract.daily_pay_cents / 100.0, floorf(client.daily_pay_eur.x), ceilf(client.daily_pay_eur.y))
		assert_eq(contract.penalty_cents, roundi(contract.daily_pay_cents * client.penalty_ratio))
		assert_gte(contract.offer_expires_day, 3)
		assert_true(client.quality_benches.has(String(contract.bench_id)))


func test_same_seed_gives_same_offer() -> void:
	var client: ClientProfile = _data.clients.find(&"smb")
	var a: Contract = ContractGenerator.generate(client, 1, 0, RngService.new(7))
	var b: Contract = ContractGenerator.generate(client, 1, 0, RngService.new(7))
	assert_eq(a.client_name, b.client_name)
	assert_eq(a.daily_pay_cents, b.daily_pay_cents)
	assert_eq(a.min_score, b.min_score)


func test_pick_client_respects_weights() -> void:
	var clients: Array[ClientProfile] = _data.clients.all()
	var rng: RngService = RngService.new(1)
	var students: int = 0
	for i: int in 2000:
		if ContractGenerator.pick_client(clients, rng).id == &"student":
			students += 1
	var total: float = 0.0
	for client: ClientProfile in clients:
		total += client.weight
	assert_almost_eq(students / 2000.0, _data.clients.find(&"student").weight / total, 0.04)
