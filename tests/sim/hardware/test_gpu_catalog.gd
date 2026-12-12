extends GutTest


func _valid_record() -> Dictionary:
	return {
		"id": "test_gpu", "name": "Test", "vendor": "Nvidio", "segment": "consumer",
		"vram_gb": 24, "bandwidth_gbps": 1000, "fp16_tflops": 300,
		"power_watts": 400, "price_eur": 2000,
	}


func test_game_catalog_loads_without_errors() -> void:
	var reader: DataReader = DataReader.new()
	var catalog: GpuCatalog = GpuCatalog.load_file(reader)
	assert_eq(reader.errors(), [] as Array[String], "data/gpus.json doit être valide.")
	assert_gt(catalog.size(), 5)


func test_starting_gpu_matches_dev_pc() -> void:
	var catalog: GpuCatalog = GpuCatalog.load_file(DataReader.new())
	var gpu: GpuSpec = catalog.find(&"radeom_rx_6600")
	assert_not_null(gpu)
	assert_eq(gpu.vram_gb, 8.0)
	assert_eq(gpu.segment, GpuSpec.Segment.CONSUMER)


func test_shady_gpu_lies_about_vram() -> void:
	var gpu: GpuSpec = GpuCatalog.load_file(DataReader.new()).find(&"deepdiscount_gpumax_9000")
	assert_true(gpu.is_mislabeled())
	assert_gt(gpu.advertised_vram_gb, gpu.vram_gb)
	assert_gt(gpu.failure_rate_per_day, 0.01, "Le matériel bancal tombe souvent en panne.")


func test_honest_gpu_defaults() -> void:
	var reader: DataReader = DataReader.new()
	var gpu: GpuSpec = GpuSpec.from_dict(_valid_record(), "ctx", reader)
	assert_false(reader.has_errors())
	assert_eq(gpu.advertised_vram_gb, gpu.vram_gb)
	assert_false(gpu.is_mislabeled())
	assert_almost_eq(gpu.failure_rate_per_day, 0.0005, 1e-9)


func test_unknown_segment_is_reported() -> void:
	var record: Dictionary = _valid_record()
	record["segment"] = "spatial"
	var reader: DataReader = DataReader.new()
	GpuSpec.from_dict(record, "ctx", reader)
	assert_string_contains(reader.errors()[0], "segment")


func test_advertised_vram_below_real_is_reported() -> void:
	var record: Dictionary = _valid_record()
	record["advertised_vram_gb"] = 12
	var reader: DataReader = DataReader.new()
	GpuSpec.from_dict(record, "ctx", reader)
	assert_true(reader.has_errors())


func test_duplicate_ids_are_reported() -> void:
	var reader: DataReader = DataReader.new()
	var records: Array[Dictionary] = [_valid_record(), _valid_record()]
	var catalog: GpuCatalog = GpuCatalog.from_records(records, "ctx", reader)
	assert_eq(catalog.size(), 1)
	assert_true(reader.has_errors())


func test_every_game_gpu_has_a_flavor_text() -> void:
	for gpu: GpuSpec in GpuCatalog.load_file(DataReader.new()).all():
		assert_ne(gpu.flavor_text, "", "%s n'a pas de phrase d'ambiance." % gpu.name)
