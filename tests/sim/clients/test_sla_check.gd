extends GutTest

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _deployment(gpu_id: StringName, model_id: StringName, quant_id: StringName) -> Deployment:
	var deployment: Deployment = Deployment.new(&"test", "Test", _data.gpus.find(gpu_id), 1)
	deployment.model_id = model_id
	deployment.quant_id = quant_id
	return deployment


func _contract(concurrent: int, min_tps: float, max_s: float, min_score: float) -> Contract:
	var contract: Contract = Contract.new()
	contract.workload = Workload.new(concurrent, 500, 300)
	contract.min_stream_tps = min_tps
	contract.max_response_s = max_s
	contract.bench_id = &"mmlol"
	contract.min_score = min_score
	return contract


func test_easy_contract_is_met_by_a_7b_on_the_starting_gpu() -> void:
	var result: SlaResult = SlaCheck.evaluate(_contract(1, 8, 60, 40),
			_deployment(&"radeom_rx_6600", &"qwan_2_5_7b", &"q4"), 1, _data)
	assert_true(result.ok, result.summary())
	assert_gt(result.estimate.stream_tokens_per_s, 8.0)


func test_model_too_big_for_vram_fails() -> void:
	var result: SlaResult = SlaCheck.evaluate(_contract(1, 1, 999, 0),
			_deployment(&"radeom_rx_6600", &"lama_3_1_70b", &"q4"), 1, _data)
	assert_false(result.ok)
	assert_string_contains(result.failures[0], "VRAM")


func test_each_unmet_requirement_is_reported() -> void:
	var result: SlaResult = SlaCheck.evaluate(_contract(1, 500, 0.5, 99),
			_deployment(&"radeom_rx_6600", &"gemmo_2_2b", &"q4"), 1, _data)
	assert_false(result.ok)
	assert_eq(result.failures.size(), 3, "Débit, latence et score sont tous ratés.")


func test_more_concurrent_load_slows_each_stream() -> void:
	var deployment: Deployment = _deployment(&"rtx_4090", &"qwan_2_5_7b", &"q4")
	var light: SlaResult = SlaCheck.evaluate(_contract(1, 0, 999, 0), deployment, 1, _data)
	var heavy: SlaResult = SlaCheck.evaluate(_contract(1, 0, 999, 0), deployment, 128, _data)
	assert_lt(heavy.estimate.stream_tokens_per_s, light.estimate.stream_tokens_per_s)


func test_idle_machine_fails_every_contract() -> void:
	var deployment: Deployment = Deployment.new(&"idle", "Vide", _data.gpus.find(&"rtx_4090"), 1)
	var result: SlaResult = SlaCheck.evaluate(_contract(1, 0, 999, 0), deployment, 1, _data)
	assert_false(result.ok)
	assert_string_contains(result.failures[0], "Aucun modèle")
