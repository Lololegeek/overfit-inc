extends GutTest

const CONTEXT: String = "test[0]"

var _reader: DataReader


func before_each() -> void:
	_reader = DataReader.new()


func test_reads_valid_fields_without_errors() -> void:
	var data: Dictionary = {"name": "RTX", "vram": 24, "ratio": 0.5, "count": 3.0, "open": true}
	assert_eq(_reader.read_string(data, "name", CONTEXT), "RTX")
	assert_eq(_reader.read_float(data, "vram", CONTEXT), 24.0)
	assert_eq(_reader.read_float(data, "ratio", CONTEXT, 0.0, 1.0), 0.5)
	assert_eq(_reader.read_int(data, "count", CONTEXT), 3, "Un flottant JSON entier est accepté.")
	assert_true(_reader.read_optional_bool(data, "open", CONTEXT, false))
	assert_false(_reader.has_errors())


func test_missing_required_fields_are_reported_with_context() -> void:
	_reader.read_string({}, "name", CONTEXT)
	_reader.read_float({}, "vram", CONTEXT)
	assert_eq(_reader.errors().size(), 2)
	assert_string_contains(_reader.errors()[0], CONTEXT)
	assert_string_contains(_reader.errors()[0], "name")


func test_empty_string_is_an_error() -> void:
	_reader.read_string({"name": ""}, "name", CONTEXT)
	assert_true(_reader.has_errors())


func test_out_of_range_number_is_reported() -> void:
	var value: float = _reader.read_float({"ratio": 1.5}, "ratio", CONTEXT, 0.0, 1.0)
	assert_eq(value, 1.5)
	assert_true(_reader.has_errors())


func test_non_integer_is_rejected_for_int_fields() -> void:
	_reader.read_int({"count": 2.5}, "count", CONTEXT)
	assert_true(_reader.has_errors())


func test_wrong_type_is_reported() -> void:
	_reader.read_float({"vram": "24"}, "vram", CONTEXT)
	assert_true(_reader.has_errors())


func test_optional_fields_use_defaults() -> void:
	assert_eq(_reader.read_optional_float({}, "x", CONTEXT, 7.0), 7.0)
	assert_eq(_reader.read_optional_string({}, "x", CONTEXT, "défaut"), "défaut")
	assert_false(_reader.read_optional_bool({}, "x", CONTEXT, false))
	assert_true(_reader.read_optional_float_map({}, "x", CONTEXT).is_empty())
	assert_false(_reader.has_errors())


func test_float_map_reads_numbers_and_rejects_others() -> void:
	var map: Dictionary[StringName, float] = _reader.read_optional_float_map(
		{"skills": {"code": 0.02, "math": "beaucoup"}}, "skills", CONTEXT)
	assert_eq(map.get(&"code"), 0.02)
	assert_false(map.has(&"math"))
	assert_eq(_reader.errors().size(), 1)


func test_read_range_accepts_ordered_pairs() -> void:
	var reader: DataReader = DataReader.new()
	assert_eq(reader.read_range({"r": [2, 5.5]}, "r", "ctx", 0.0, 10.0), Vector2(2.0, 5.5))
	assert_false(reader.has_errors())


func test_read_range_rejects_bad_pairs() -> void:
	var reader: DataReader = DataReader.new()
	reader.read_range({"r": [5, 2]}, "r", "ctx")
	reader.read_range({"r": [1]}, "r", "ctx")
	reader.read_range({"r": [1, 20]}, "r", "ctx", 0.0, 10.0)
	assert_eq(reader.errors().size(), 3)


func test_read_string_list() -> void:
	var reader: DataReader = DataReader.new()
	assert_eq(reader.read_string_list({"l": ["a", "b"]}, "l", "ctx"), PackedStringArray(["a", "b"]))
	reader.read_string_list({"l": []}, "l", "ctx")
	reader.read_string_list({"l": ["a", 3]}, "l", "ctx")
	assert_eq(reader.errors().size(), 2)
