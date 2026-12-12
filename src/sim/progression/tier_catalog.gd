class_name TierCatalog
extends RefCounted
## Les paliers dans l'ordre (data/tiers.json). Le premier commence à 0 €.

const DEFAULT_PATH: String = "res://data/tiers.json"
const ROOT_KEY: String = "tiers"

var _tiers: Array[TierDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> TierCatalog:
	var catalog: TierCatalog = TierCatalog.new()
	var index: CatalogIndex = CatalogIndex.new()
	var records: Array[Dictionary] = JsonLoader.load_records(path, ROOT_KEY, reader)
	for i: int in records.size():
		var context: String = "%s[%d]" % [path, i]
		var def: TierDef = TierDef.from_dict(records[i], context, reader)
		index.add(def.id, def, context, reader)
		if not catalog._tiers.is_empty() and def.min_cash_cents <= catalog._tiers[catalog._tiers.size() - 1].min_cash_cents:
			reader.add_error(context, "les seuils des paliers doivent être croissants")
		catalog._tiers.append(def)
	if catalog._tiers.is_empty():
		reader.add_error(path, "il faut au moins un palier")
	elif catalog._tiers[0].min_cash_cents != 0:
		reader.add_error(path, "le premier palier doit commencer à 0 €")
	return catalog


func at(index: int) -> TierDef:
	return _tiers[clampi(index, 0, _tiers.size() - 1)]


func all() -> Array[TierDef]:
	return _tiers.duplicate()


func size() -> int:
	return _tiers.size()
