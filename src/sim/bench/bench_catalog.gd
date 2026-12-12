class_name BenchCatalog
extends RefCounted
## Catalogue des benchmarks.

const DEFAULT_PATH: String = "res://data/benches.json"
const ROOT_KEY: String = "benches"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> BenchCatalog:
	return from_records(JsonLoader.load_records(path, ROOT_KEY, reader), path, reader)


static func from_records(records: Array[Dictionary], source: String, reader: DataReader) -> BenchCatalog:
	var catalog: BenchCatalog = BenchCatalog.new()
	for i: int in records.size():
		var context: String = "%s[%d]" % [source, i]
		var bench: BenchDef = BenchDef.from_dict(records[i], context, reader)
		catalog._index.add(bench.id, bench, context, reader)
	return catalog


func find(id: StringName) -> BenchDef:
	return _index.find(id) as BenchDef


func all() -> Array[BenchDef]:
	var result: Array[BenchDef] = []
	for item: RefCounted in _index.items():
		result.append(item as BenchDef)
	return result


func size() -> int:
	return _index.size()
