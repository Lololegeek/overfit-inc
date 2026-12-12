extends GutTest


func test_keeps_file_order_and_finds_by_id() -> void:
	var reader: DataReader = DataReader.new()
	var index: CatalogIndex = CatalogIndex.new()
	var first: RefCounted = RefCounted.new()
	var second: RefCounted = RefCounted.new()
	index.add(&"b", first, "ctx", reader)
	index.add(&"a", second, "ctx", reader)
	assert_eq(index.ids(), [&"b", &"a"] as Array[StringName])
	assert_same(index.find(&"a"), second)
	assert_null(index.find(&"z"))
	assert_eq(index.size(), 2)


func test_duplicate_id_is_rejected() -> void:
	var reader: DataReader = DataReader.new()
	var index: CatalogIndex = CatalogIndex.new()
	var original: RefCounted = RefCounted.new()
	index.add(&"a", original, "ctx[0]", reader)
	index.add(&"a", RefCounted.new(), "ctx[1]", reader)
	assert_eq(index.size(), 1)
	assert_same(index.find(&"a"), original, "Le premier gagne.")
	assert_string_contains(reader.errors()[0], "double")


func test_empty_id_is_rejected() -> void:
	var reader: DataReader = DataReader.new()
	var index: CatalogIndex = CatalogIndex.new()
	index.add(&"", RefCounted.new(), "ctx", reader)
	assert_eq(index.size(), 0)
	assert_true(reader.has_errors())
