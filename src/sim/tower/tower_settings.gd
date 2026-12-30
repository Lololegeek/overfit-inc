class_name TowerSettings
extends RefCounted
## Plan du Gratte-Cloud, le siège que l'on construit étage par étage
## (data/tower.json).

const DEFAULT_PATH: String = "res://data/tower.json"
const ROOT_KEY: String = "tower"

## Part du prix de l'étage pour changer son aménagement après coup.
var refit_share: float = 0.5
var refit_days: int = 3
var floors: Array[TowerFloorDef] = []
## Nouvelles du chantier, dans le bilan du soir.
var site_lines: PackedStringArray


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> TowerSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TowerSettings:
	var settings: TowerSettings = TowerSettings.new()
	settings.refit_share = reader.read_float(data, "refit_share", context, 0.0, 1.0)
	settings.refit_days = reader.read_int(data, "refit_days", context, 1, 60)
	settings.site_lines = reader.read_string_list(data, "site_lines", context)
	var ids: Dictionary[StringName, bool] = {}
	var records: Array[Dictionary] = reader.read_records(data, "floors", context)
	for index: int in records.size():
		var floor_def: TowerFloorDef = TowerFloorDef.from_dict(records[index], "%s.floors[%d]" % [context, index], reader)
		for option: TowerOptionDef in floor_def.options:
			if ids.has(option.id):
				reader.add_error(context, "aménagement en double « %s »" % option.id)
			ids[option.id] = true
		settings.floors.append(floor_def)
	return settings


func size() -> int:
	return floors.size()
