class_name EventCatalog
extends RefCounted
## Catalogue des événements (data/events.json).

const DEFAULT_PATH: String = "res://data/events.json"
const ROOT_KEY: String = "events"
const AMOUNT_TAG: String = "{amount}"

var _index: CatalogIndex = CatalogIndex.new()
## Multiplicateur des montants des événements « cash », par palier : une
## amende de garage ne fait pas peur à une licorne.
var cash_scale_by_tier: PackedFloat64Array = PackedFloat64Array([1.0])


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> EventCatalog:
	var catalog: EventCatalog = EventCatalog.new()
	var records: Array[Dictionary] = JsonLoader.load_records(path, ROOT_KEY, reader)
	for i: int in records.size():
		var context: String = "%s[%d]" % [path, i]
		var def: EventDef = EventDef.from_dict(records[i], context, reader)
		catalog._index.add(def.id, def, context, reader)
		if def.effect == &"cash":
			for line: String in def.lines:
				if not line.contains(AMOUNT_TAG):
					reader.add_error(context, "une phrase d'événement « cash » doit contenir %s" % AMOUNT_TAG)
	var root: Dictionary = JsonLoader.load_object(path, reader)
	if root.has("cash_scale_by_tier"):
		catalog.cash_scale_by_tier = reader.read_number_list(root, "cash_scale_by_tier", path, 0.0, 100000.0)
	return catalog


## Multiplicateur des montants au palier `tier` (le dernier connu au-delà).
func cash_scale(tier: int) -> float:
	if cash_scale_by_tier.is_empty():
		return 1.0
	return cash_scale_by_tier[clampi(tier, 0, cash_scale_by_tier.size() - 1)]


func find(id: StringName) -> EventDef:
	return _index.find(id) as EventDef


func all() -> Array[EventDef]:
	var result: Array[EventDef] = []
	for item: RefCounted in _index.items():
		result.append(item as EventDef)
	return result


func size() -> int:
	return _index.size()
