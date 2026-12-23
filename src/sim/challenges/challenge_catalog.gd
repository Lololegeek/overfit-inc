class_name ChallengeCatalog
extends RefCounted
## Les défis de la semaine (data/challenges.json).

const DEFAULT_PATH: String = "res://data/challenges.json"
const ROOT_KEY: String = "challenges"
const WEEK_DAYS: int = 7

## Premier jour où un défi peut commencer (laisse le temps de s'installer).
var first_day: int = 3
var list: Array[ChallengeDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> ChallengeCatalog:
	var data: Dictionary = DataReader.settings_root(path, ROOT_KEY, reader)
	var catalog: ChallengeCatalog = ChallengeCatalog.new()
	catalog.first_day = reader.read_int(data, "first_day", path, 0, 365)
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "list", path):
		var def: ChallengeDef = ChallengeDef.from_dict(record, "%s.list" % path, reader)
		if ids.has(def.id):
			reader.add_error(path, "défi en double « %s »" % def.id)
		ids[def.id] = true
		catalog.list.append(def)
	if catalog.list.size() < 2:
		reader.add_error(path, "il faut au moins deux défis")
	return catalog


func find(id: StringName) -> ChallengeDef:
	for def: ChallengeDef in list:
		if def.id == id:
			return def
	return null


## Défis possibles à ce palier, sans `except` (pour ne pas répéter la semaine
## passée) ; avec `company`, seulement ceux dont elle remplit les prérequis.
func available(tier_index: int, except: StringName, company: Company = null) -> Array[ChallengeDef]:
	var result: Array[ChallengeDef] = []
	for def: ChallengeDef in list:
		if def.min_tier <= tier_index and def.id != except and def.fits(company):
			result.append(def)
	return result


func size() -> int:
	return list.size()
