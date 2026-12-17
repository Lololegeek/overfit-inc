extends GutTest


func test_game_catalog_loads_sixteen_client_types() -> void:
	var data: GameData = GameData.load_all()
	assert_eq(data.errors(), [] as Array[String])
	assert_eq(data.clients.size(), 16)


func test_only_students_trust_a_brand_new_company() -> void:
	var clients: ClientCatalog = GameData.load_all().clients
	var available: Array[ClientProfile] = clients.available_at(0.0)
	assert_eq(available.size(), 1)
	assert_eq(available[0].id, &"student")
	assert_eq(clients.available_at(100.0).size(), 16)


func test_unknown_quality_bench_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	var benches: BenchCatalog = BenchCatalog.load_file(reader)
	var record: Dictionary = JsonLoader.load_records(ClientCatalog.DEFAULT_PATH, ClientCatalog.ROOT_KEY, reader)[0]
	record["quality_benches"] = ["bench_imaginaire"]
	ClientCatalog.from_records([record] as Array[Dictionary], "ctx", reader, benches)
	assert_string_contains(reader.errors()[0], "bench inconnu")


func test_new_clients_have_a_mail_style_and_unlock_with_reputation() -> void:
	var data: GameData = GameData.load_all()
	for id: StringName in [&"bakery", &"ai_wrapper", &"agent_swarm", &"pigeon_lab"]:
		assert_not_null(data.clients.find(id), String(id))
		assert_not_null(data.mail.find(id), "Style de mail pour %s." % id)
	assert_true(data.clients.find(&"bakery").is_available_at(5.0), "La boulangerie arrive tôt.")
	assert_false(data.clients.find(&"pigeon_lab").is_available_at(20.0), "Le pigeon attend une vraie réputation.")
	assert_true(data.clients.find(&"pigeon_lab").is_available_at(40.0))
