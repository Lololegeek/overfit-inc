extends GutTest
## Les modèles de départ doivent retomber près de leurs scores réels
## (MMLU, HumanEval, GSM8K), avec une tolérance large.

var _models: ModelCatalog
var _quants: QuantizationCatalog
var _benches: BenchCatalog
var _scaling: ScalingCoefficients


func before_all() -> void:
	var reader: DataReader = DataReader.new()
	_models = ModelCatalog.load_file(reader)
	_quants = QuantizationCatalog.load_file(reader)
	_benches = BenchCatalog.load_file(reader)
	_scaling = ScalingCoefficients.load_file(reader)
	assert_eq(reader.errors(), [] as Array[String])


func _expected(model_id: StringName, bench_id: StringName, quant_id: StringName = &"fp16") -> float:
	return BenchScore.expected(_models.find(model_id), _quants.find(quant_id), _benches.find(bench_id), _scaling)


func test_catalog_has_the_four_mvp_benches() -> void:
	for id: StringName in [&"mmlol", &"humanevil", &"gsm8kilo", &"babel_bench"]:
		assert_not_null(_benches.find(id), "Bench manquant : %s" % id)


func test_mmlol_scores_are_close_to_real_mmlu() -> void:
	assert_between(_expected(&"lama_3_1_8b", &"mmlol"), 63.0, 73.0, "MMLU réel ~68.")
	assert_between(_expected(&"lama_3_1_70b", &"mmlol"), 78.0, 88.0, "MMLU réel ~83.")
	assert_between(_expected(&"mistrale_7b", &"mmlol"), 57.0, 67.0, "MMLU réel ~62.")
	assert_between(_expected(&"deepsick_v3", &"mmlol"), 83.0, 92.0, "MMLU réel ~88.")


func test_bigger_models_score_higher_everywhere() -> void:
	for bench: BenchDef in _benches.all():
		assert_gt(_expected(&"lama_3_1_70b", bench.id), _expected(&"lama_3_1_8b", bench.id), bench.name)
		assert_gt(_expected(&"deepsick_v3", bench.id), _expected(&"lama_3_1_70b", bench.id), bench.name)


func test_skills_make_specialists_win_their_domain() -> void:
	var qwan_math: float = _expected(&"qwan_2_5_7b", &"gsm8kilo")
	var lama_math: float = _expected(&"lama_3_1_8b", &"gsm8kilo")
	assert_gt(qwan_math, lama_math + 3.0, "Qwan est spécialisé en maths.")


func test_aggressive_quantization_hurts() -> void:
	var fp16: float = _expected(&"lama_3_1_8b", &"mmlol", &"fp16")
	var q4: float = _expected(&"lama_3_1_8b", &"mmlol", &"q4")
	var q2: float = _expected(&"lama_3_1_8b", &"mmlol", &"q2")
	assert_between(fp16 - q4, 0.5, 5.0, "Q4 coûte quelques points.")
	assert_gt(fp16 - q2, 15.0, "Q2 effondre le modèle.")


func test_scores_stay_within_bounds() -> void:
	var rng: RngService = RngService.new(11)
	for bench: BenchDef in _benches.all():
		for model: ModelSpec in _models.all():
			for i: int in 20:
				var score: float = BenchScore.evaluate(model, _quants.find(&"q2"), bench, _scaling, rng)
				assert_between(score, bench.floor, bench.ceiling)


func test_evaluation_is_deterministic_for_a_seed() -> void:
	var model: ModelSpec = _models.find(&"qwan_2_5_32b")
	var bench: BenchDef = _benches.find(&"humanevil")
	var quant: Quantization = _quants.find(&"q8")
	var first: float = BenchScore.evaluate(model, quant, bench, _scaling, RngService.new(2026))
	var second: float = BenchScore.evaluate(model, quant, bench, _scaling, RngService.new(2026))
	assert_eq(first, second)


func test_noise_averages_out_to_expected_score() -> void:
	var model: ModelSpec = _models.find(&"lama_3_1_8b")
	var bench: BenchDef = _benches.find(&"mmlol")
	var quant: Quantization = _quants.find(&"fp16")
	var rng: RngService = RngService.new(5)
	var total: float = 0.0
	for i: int in 2000:
		total += BenchScore.evaluate(model, quant, bench, _scaling, rng)
	assert_almost_eq(total / 2000.0, BenchScore.expected(model, quant, bench, _scaling), 0.1)


func test_ceiling_must_exceed_floor() -> void:
	var reader: DataReader = DataReader.new()
	BenchDef.from_dict({
		"id": "x", "name": "X", "category": "code", "floor": 50, "ceiling": 40,
		"midpoint_loss": 2.0, "loss_scale": 0.05,
	}, "ctx", reader)
	assert_string_contains(reader.errors()[0], "plafond")
