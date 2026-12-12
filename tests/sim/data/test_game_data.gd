extends GutTest


func test_all_game_data_loads_without_errors() -> void:
	var data: GameData = GameData.load_all()
	assert_eq(data.errors(), [] as Array[String], "Tous les fichiers de data/ doivent être valides.")
	assert_true(data.is_valid())


func test_every_catalog_is_populated() -> void:
	var data: GameData = GameData.load_all()
	assert_gt(data.gpus.size(), 0)
	assert_gt(data.models.size(), 0)
	assert_gt(data.quantizations.size(), 0)
	assert_gt(data.benches.size(), 0)
	assert_not_null(data.perf)
	assert_not_null(data.scaling)


func test_summary_lists_counts() -> void:
	var data: GameData = GameData.load_all()
	assert_eq(data.summary(), "%d GPU · %d modèles · %d quantifications · %d benchs · %d clients · %d hébergeurs · %d concurrents · %d événements" % [
		data.gpus.size(), data.models.size(), data.quantizations.size(), data.benches.size(), data.clients.size(),
		data.providers.size(), data.competitors.size(), data.events.size()])
