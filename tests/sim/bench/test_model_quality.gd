extends GutTest

var _models: ModelCatalog
var _quants: QuantizationCatalog
var _scaling: ScalingCoefficients


func before_all() -> void:
	var reader: DataReader = DataReader.new()
	_models = ModelCatalog.load_file(reader)
	_quants = QuantizationCatalog.load_file(reader)
	_scaling = ScalingCoefficients.load_file(reader)
	assert_eq(reader.errors(), [] as Array[String])


func _record(params_b: float, tokens_t: float) -> Dictionary:
	return {
		"id": "m", "name": "M", "publisher": "P", "architecture": "dense",
		"params_b": params_b, "context_length": 8192, "training_tokens_t": tokens_t,
		"kv_kb_per_token": 128, "license": "MIT",
	}


func _model(params_b: float, tokens_t: float) -> ModelSpec:
	return ModelSpec.from_dict(_record(params_b, tokens_t), "ctx", DataReader.new())


func test_lama_8b_matches_chinchilla_order_of_magnitude() -> void:
	var loss: float = ModelQuality.base_loss(_models.find(&"lama_3_1_8b"), _scaling)
	assert_almost_eq(loss, 1.949, 0.005)


func test_more_params_lowers_loss() -> void:
	assert_lt(ModelQuality.base_loss(_model(70.0, 15.0), _scaling), ModelQuality.base_loss(_model(8.0, 15.0), _scaling))


func test_more_data_lowers_loss() -> void:
	assert_lt(ModelQuality.base_loss(_model(8.0, 30.0), _scaling), ModelQuality.base_loss(_model(8.0, 2.0), _scaling))


func test_loss_never_goes_below_irreducible() -> void:
	assert_gt(ModelQuality.base_loss(_model(100_000.0, 10_000.0), _scaling), _scaling.irreducible_loss)


func test_data_quality_multiplies_effective_tokens() -> void:
	var record: Dictionary = _record(8.0, 10.0)
	record["data_quality"] = 2.0
	var model: ModelSpec = ModelSpec.from_dict(record, "ctx", DataReader.new())
	assert_almost_eq(ModelQuality.effective_training_tokens_t(model), 20.0, 1e-9)
	assert_almost_eq(ModelQuality.base_loss(model, _scaling), ModelQuality.base_loss(_model(8.0, 20.0), _scaling), 1e-9)


func test_moe_capacity_sits_between_active_and_total() -> void:
	var moe: ModelSpec = _models.find(&"mixtrale_8x7b")
	var effective: float = ModelQuality.effective_params_b(moe, _scaling)
	assert_gt(effective, moe.active_params_b)
	assert_lt(effective, moe.params_b)


func test_quantization_adds_its_penalty() -> void:
	var model: ModelSpec = _models.find(&"lama_3_1_8b")
	var q4: Quantization = _quants.find(&"q4")
	assert_almost_eq(ModelQuality.loss(model, q4, _scaling), ModelQuality.base_loss(model, _scaling) + q4.loss_penalty, 1e-9)


func test_catalog_ranking_is_plausible() -> void:
	var deepsick: float = ModelQuality.base_loss(_models.find(&"deepsick_v3"), _scaling)
	var lama_70b: float = ModelQuality.base_loss(_models.find(&"lama_3_1_70b"), _scaling)
	var lama_8b: float = ModelQuality.base_loss(_models.find(&"lama_3_1_8b"), _scaling)
	var mistrale: float = ModelQuality.base_loss(_models.find(&"mistrale_7b"), _scaling)
	assert_lt(deepsick, lama_70b)
	assert_lt(lama_70b, lama_8b)
	assert_lt(lama_8b, mistrale)
