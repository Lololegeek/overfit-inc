extends GutTest
## Les valeurs de référence sont comparées à des ordres de grandeur réels
## (llama.cpp / vLLM) avec une tolérance large : on vérifie le réalisme, pas la décimale.

var _gpus: GpuCatalog
var _models: ModelCatalog
var _quants: QuantizationCatalog
var _coeffs: PerfCoefficients


func before_all() -> void:
	var reader: DataReader = DataReader.new()
	_gpus = GpuCatalog.load_file(reader)
	_models = ModelCatalog.load_file(reader)
	_quants = QuantizationCatalog.load_file(reader)
	_coeffs = PerfCoefficients.load_file(reader)
	assert_eq(reader.errors(), [] as Array[String])


func _estimate(model_id: StringName, quant_id: StringName, gpu_id: StringName,
		gpu_count: int = 1, workload: Workload = Workload.new()) -> InferenceEstimate:
	return InferencePerf.estimate(_models.find(model_id), _quants.find(quant_id), _gpus.find(gpu_id),
		gpu_count, workload, _coeffs)


func test_coefficients_file_matches_defaults() -> void:
	var defaults: PerfCoefficients = PerfCoefficients.new()
	assert_eq(_coeffs.bandwidth_efficiency, defaults.bandwidth_efficiency)
	assert_eq(_coeffs.tensor_parallel_efficiency, defaults.tensor_parallel_efficiency)


func test_weights_size_follows_quantization() -> void:
	var model: ModelSpec = _models.find(&"lama_3_1_8b")
	assert_almost_eq(InferencePerf.weights_gb(model, _quants.find(&"fp16")), 16.0, 0.01)
	assert_almost_eq(InferencePerf.weights_gb(model, _quants.find(&"q4")), 4.8, 0.01)


func test_8b_q4_on_rtx_4090_is_realistic() -> void:
	var result: InferenceEstimate = _estimate(&"lama_3_1_8b", &"q4", &"rtx_4090")
	assert_true(result.fits)
	assert_between(result.stream_tokens_per_s, 100.0, 160.0, "Ordre de grandeur réel : ~130 tokens/s.")
	assert_between(result.time_to_first_token_s, 0.01, 0.2)


func test_starting_pc_runs_a_quantized_8b_slowly() -> void:
	var q4: InferenceEstimate = _estimate(&"lama_3_1_8b", &"q4", &"radeom_rx_6600")
	assert_true(q4.fits, "Un 8B en Q4 tient dans 8 Go.")
	assert_between(q4.stream_tokens_per_s, 20.0, 40.0)
	assert_false(_estimate(&"lama_3_1_8b", &"fp16", &"radeom_rx_6600").fits, "Un 8B en FP16 ne tient pas dans 8 Go.")


func test_70b_needs_two_consumer_gpus_in_q4() -> void:
	assert_false(_estimate(&"lama_3_1_70b", &"q4", &"rtx_4090", 1).fits)
	var dual: InferenceEstimate = _estimate(&"lama_3_1_70b", &"q4", &"rtx_4090", 2)
	assert_true(dual.fits)
	assert_eq(dual.vram_available_gb, 48.0)


func test_failed_fit_reports_zero_speed() -> void:
	var result: InferenceEstimate = _estimate(&"lama_3_1_70b", &"fp16", &"rtx_4060")
	assert_false(result.fits)
	assert_eq(result.total_tokens_per_s, 0.0)
	assert_gt(result.vram_required_gb, result.vram_available_gb)


func test_moe_generates_faster_than_its_size_suggests() -> void:
	var moe: InferenceEstimate = _estimate(&"mixtrale_8x7b", &"q4", &"h110")
	var dense_70b: InferenceEstimate = _estimate(&"lama_3_1_70b", &"q4", &"h110")
	assert_gt(moe.stream_tokens_per_s, dense_70b.stream_tokens_per_s * 3.0, "Seuls 12,9 B paramètres sont actifs.")


func test_long_context_and_concurrency_grow_kv_cache() -> void:
	var model: ModelSpec = _models.find(&"lama_3_1_8b")
	var small: float = InferencePerf.kv_cache_gb(model, Workload.new(1, 512, 256))
	var big: float = InferencePerf.kv_cache_gb(model, Workload.new(16, 8000, 1000))
	assert_almost_eq(small, 128.0 * 768.0 / 1e6, 1e-9)
	assert_gt(big, small * 100.0)


func test_batching_raises_total_throughput_until_compute_bound() -> void:
	var solo: InferenceEstimate = _estimate(&"lama_3_1_8b", &"q4", &"rtx_4090", 1, Workload.new(1))
	var batch: InferenceEstimate = _estimate(&"lama_3_1_8b", &"q4", &"rtx_4090", 1, Workload.new(8))
	var crowd: InferenceEstimate = _estimate(&"lama_3_1_8b", &"q4", &"rtx_4090", 1, Workload.new(200, 64, 64))
	assert_almost_eq(batch.total_tokens_per_s, solo.total_tokens_per_s * 8.0, 0.01)
	assert_false(batch.compute_bound)
	assert_true(crowd.compute_bound, "Avec 200 requêtes, le calcul devient la limite.")
	assert_lt(crowd.stream_tokens_per_s, solo.stream_tokens_per_s, "Chaque requête ralentit quand le serveur sature.")


func test_parallel_scaling_has_diminishing_returns() -> void:
	assert_eq(InferencePerf.parallel_scaling(1, _coeffs), 1.0)
	assert_almost_eq(InferencePerf.parallel_scaling(2, _coeffs), 1.7, 1e-6)
	assert_almost_eq(InferencePerf.parallel_scaling(4, _coeffs), 4.0 * 0.85 * 0.85, 1e-6)
	assert_lt(InferencePerf.parallel_scaling(8, _coeffs), 8.0)


func test_response_time_combines_prefill_and_generation() -> void:
	var workload: Workload = Workload.new(1, 1000, 500)
	var result: InferenceEstimate = _estimate(&"qwan_2_5_7b", &"q8", &"a110", 1, workload)
	var expected: float = result.time_to_first_token_s + 500.0 / result.stream_tokens_per_s
	assert_almost_eq(result.response_time_s, expected, 1e-6)


func test_coefficients_fall_back_to_defaults_and_validate_ranges() -> void:
	var reader: DataReader = DataReader.new()
	var coeffs: PerfCoefficients = PerfCoefficients.from_dict({"bandwidth_efficiency": 0.7}, "ctx", reader)
	assert_eq(coeffs.bandwidth_efficiency, 0.7)
	assert_eq(coeffs.compute_efficiency, PerfCoefficients.new().compute_efficiency)
	PerfCoefficients.from_dict({"bandwidth_efficiency": 3.0}, "ctx", reader)
	assert_true(reader.has_errors(), "Une efficacité > 1 est rejetée.")
