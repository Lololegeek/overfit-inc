class_name EventCatalog
extends RefCounted
## Catalogue des événements (data/events.json).

const DEFAULT_PATH: String = "res://data/events.json"
const ROOT_KEY: String = "events"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> EventCatalog:
	var catalog: EventCatalog = EventCatalog.new()
	var records: Array[Dictionary] = JsonLoader.load_records(path, ROOT_KEY, reader)
	for i: int in records.size():
		var context: String = "%s[%d]" % [path, i]
		var def: EventDef = EventDef.from_dict(records[i], context, reader)
		catalog._index.add(def.id, def, context, reader)
	return catalog


func find(id: StringName) -> EventDef:
	return _index.find(id) as EventDef


func all() -> Array[EventDef]:
	var result: Array[EventDef] = []
	for item: RefCounted in _index.items():
		result.append(item as EventDef)
	return result


func size() -> int:
	return _index.size()
