extends GutTest

const VALID_PATH: String = "res://tests/fixtures/records_valid.json"
const BROKEN_PATH: String = "res://tests/fixtures/records_broken.json"


func test_loads_records_and_reports_non_objects() -> void:
	var reader: DataReader = DataReader.new()
	var records: Array[Dictionary] = JsonLoader.load_records(VALID_PATH, "items", reader)
	assert_eq(records.size(), 2)
	assert_eq(records[1].get("id"), "b")
	assert_eq(reader.errors().size(), 1, "L'entrée texte est signalée.")
	assert_string_contains(reader.errors()[0], "[2]")


func test_missing_file_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	assert_true(JsonLoader.load_records("res://tests/fixtures/absent.json", "items", reader).is_empty())
	assert_string_contains(reader.errors()[0], "introuvable")


func test_invalid_json_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	assert_true(JsonLoader.load_records(BROKEN_PATH, "items", reader).is_empty())
	assert_string_contains(reader.errors()[0], "JSON invalide")


func test_missing_root_key_is_reported() -> void:
	var reader: DataReader = DataReader.new()
	assert_true(JsonLoader.load_records(VALID_PATH, "gpus", reader).is_empty())
	assert_string_contains(reader.errors()[0], "gpus")
