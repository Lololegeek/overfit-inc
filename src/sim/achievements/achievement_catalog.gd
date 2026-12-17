class_name AchievementCatalog
extends RefCounted
## Catalogue des trophées (data/achievements.json), dans l'ordre d'affichage.

const DEFAULT_PATH: String = "res://data/achievements.json"
const ROOT_KEY: String = "achievements"

var _all: Array[AchievementDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> AchievementCatalog:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AchievementCatalog:
	var catalog: AchievementCatalog = AchievementCatalog.new()
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "list", context):
		var def: AchievementDef = AchievementDef.from_dict(record, "%s.list" % context, reader)
		if ids.has(def.id):
			reader.add_error(context, "trophée en double « %s »" % def.id)
		ids[def.id] = true
		catalog._all.append(def)
	return catalog


func all() -> Array[AchievementDef]:
	return _all.duplicate()


func size() -> int:
	return _all.size()


func find(id: StringName) -> AchievementDef:
	for def: AchievementDef in _all:
		if def.id == id:
			return def
	return null
