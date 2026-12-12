extends GutTest


func _dense_record() -> Dictionary:
	return {
		"id": "test_7b", "name": "Test 7B", "publisher": "Test", "architecture": "dense",
		"params_b": 7.0, "context_length": 8192, "training_tokens_t": 2.0,
		"kv_kb_per_token": 128, "license": "MIT",
	}


func test_game_catalog_loads_without_errors() -> void:
	var reader: DataReader = DataReader.new()
	var catalog: ModelCatalog = ModelCatalog.load_file(reader)
	assert_eq(reader.errors(), [] as Array[String], "data/open_weight_models.json doit être valide.")
	assert_gt(catalog.size(), 5)


func test_all_starting_models_are_open_weights() -> void:
	for model: ModelSpec in ModelCatalog.load_file(DataReader.new()).all():
		assert_true(model.open_weights, "%s doit être open-weight." % model.name)


func test_dense_model_activates_all_params() -> void:
	var model: ModelSpec = ModelCatalog.load_file(DataReader.new()).find(&"lama_3_1_8b")
	assert_false(model.is_moe())
	assert_eq(model.active_params_b, model.params_b)


func test_moe_model_activates_a_fraction() -> void:
	var model: ModelSpec = ModelCatalog.load_file(DataReader.new()).find(&"deepsick_v3")
	assert_true(model.is_moe())
	assert_lt(model.active_params_b, model.params_b)


func test_skill_bonus_defaults_to_zero() -> void:
	var model: ModelSpec = ModelCatalog.load_file(DataReader.new()).find(&"qwan_2_5_7b")
	assert_gt(model.skill_bonus(&"math"), 0.0)
	assert_eq(model.skill_bonus(&"cuisine"), 0.0)


func test_dense_with_fewer_active_params_is_rejected() -> void:
	var record: Dictionary = _dense_record()
	record["active_params_b"] = 3.0
	var reader: DataReader = DataReader.new()
	ModelSpec.from_dict(record, "ctx", reader)
	assert_string_contains(reader.errors()[0], "dense")


func test_moe_without_fewer_active_params_is_rejected() -> void:
	var record: Dictionary = _dense_record()
	record["architecture"] = "moe"
	var reader: DataReader = DataReader.new()
	ModelSpec.from_dict(record, "ctx", reader)
	assert_string_contains(reader.errors()[0], "MoE")


func test_unknown_architecture_is_reported() -> void:
	var record: Dictionary = _dense_record()
	record["architecture"] = "quantique"
	var reader: DataReader = DataReader.new()
	ModelSpec.from_dict(record, "ctx", reader)
	assert_string_contains(reader.errors()[0], "architecture")


func test_every_game_model_has_a_flavor_text() -> void:
	for model: ModelSpec in ModelCatalog.load_file(DataReader.new()).all():
		assert_ne(model.flavor_text, "", "%s n'a pas de phrase d'ambiance." % model.name)


func test_honest_model_advertises_its_real_size() -> void:
	var reader: DataReader = DataReader.new()
	var model: ModelSpec = ModelSpec.from_dict(_dense_record(), "ctx", reader)
	assert_false(reader.has_errors())
	assert_eq(model.advertised_params_b, model.params_b)
	assert_false(model.is_mislabeled())


func test_shady_model_inflates_its_size() -> void:
	var model: ModelSpec = ModelCatalog.load_file(DataReader.new()).find(&"baozilm_ultra_7b")
	assert_true(model.is_mislabeled())
	assert_gt(model.advertised_params_b, model.params_b * 5.0)


func test_advertised_params_below_real_is_reported() -> void:
	var record: Dictionary = _dense_record()
	record["advertised_params_b"] = 1.0
	var reader: DataReader = DataReader.new()
	ModelSpec.from_dict(record, "ctx", reader)
	assert_string_contains(reader.errors()[0], "annoncés")
