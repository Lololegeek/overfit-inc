extends GutTest


func test_game_catalog_loads_without_errors() -> void:
	var reader: DataReader = DataReader.new()
	var catalog: QuantizationCatalog = QuantizationCatalog.load_file(reader)
	assert_eq(reader.errors(), [] as Array[String])
	assert_not_null(catalog.find(&"fp16"))
	assert_not_null(catalog.find(&"q4"))


func test_fp16_is_two_bytes_without_penalty() -> void:
	var fp16: Quantization = QuantizationCatalog.load_file(DataReader.new()).find(&"fp16")
	assert_eq(fp16.bytes_per_weight(), 2.0)
	assert_eq(fp16.loss_penalty, 0.0)


func test_fewer_bits_cost_more_quality() -> void:
	var all: Array[Quantization] = QuantizationCatalog.load_file(DataReader.new()).all()
	for i: int in range(1, all.size()):
		assert_lt(all[i].bits_per_weight, all[i - 1].bits_per_weight, "Le fichier est trié du plus précis au moins précis.")
		assert_gt(all[i].loss_penalty, all[i - 1].loss_penalty, "%s doit dégrader plus que %s." % [all[i].label, all[i - 1].label])
