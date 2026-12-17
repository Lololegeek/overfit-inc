extends GutTest


func test_game_catalog_loads_twelve_client_types() -> void:
	var data: GameData = GameData.load_all()
	assert_eq(data.errors(), [] as Array[String])
	assert_eq(data.clients.size(), 12)


func test_only_students_trust_a_brand_new_company() -> void:
	var clients: ClientCatalog = GameData.load_all().clients
	var available: Array[ClientProfile] = clients.available_at(0.0)
	assert_eq(available.size(), 1)
	assert_eq(available[0].id, &"student")
	assert_eq(clients.available_at(100.0).size(), 12)


func test_unknown_quality_bench_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	var benches: BenchCatalog = BenchCatalog.load_file(reader)
	var record: Dictionary = JsonLoader.load_records(ClientCatalog.DEFAULT_PATH, ClientCatalog.ROOT_KEY, reader)[0]
	record["quality_benches"] = ["bench_imaginaire"]
	ClientCatalog.from_records([record] as Array[Dictionary], "ctx", reader, benches)
	assert_string_contains(reader.errors()[0], "bench inconnu")
