class_name CompetitorCatalog
extends RefCounted
## Catalogue des concurrents (data/competitors.json).

const DEFAULT_PATH: String = "res://data/competitors.json"
const ROOT_KEY: String = "competitors"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, benches: BenchCatalog, path: String = DEFAULT_PATH) -> CompetitorCatalog:
	var catalog: CompetitorCatalog = CompetitorCatalog.new()
	var records: Array[Dictionary] = JsonLoader.load_records(path, ROOT_KEY, reader)
	for i: int in records.size():
		var context: String = "%s[%d]" % [path, i]
		var def: CompetitorDef = CompetitorDef.from_dict(records[i], context, reader, benches)
		catalog._index.add(def.id, def, context, reader)
	return catalog


func find(id: StringName) -> CompetitorDef:
	return _index.find(id) as CompetitorDef


func all() -> Array[CompetitorDef]:
	var result: Array[CompetitorDef] = []
	for item: RefCounted in _index.items():
		result.append(item as CompetitorDef)
	return result


func size() -> int:
	return _index.size()
