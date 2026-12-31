class_name TowerFloorDef
extends RefCounted
## Un niveau du Gratte-Cloud (data/tower.json) : son prix, la durée du chantier
## et les aménagements entre lesquels choisir.

var title: String
var price_cents: int
var build_days: int
var min_tier: int
var options: Array[TowerOptionDef] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TowerFloorDef:
	var floor_def: TowerFloorDef = TowerFloorDef.new()
	floor_def.title = reader.read_string(data, "title", context)
	floor_def.price_cents = roundi(reader.read_float(data, "price_eur", context, 1.0) * Provider.CENTS_PER_EURO)
	floor_def.build_days = reader.read_int(data, "build_days", context, 1, 60)
	floor_def.min_tier = reader.read_int(data, "min_tier", context, 0, 20)
	for record: Dictionary in reader.read_records(data, "options", context):
		floor_def.options.append(TowerOptionDef.from_dict(record, "%s.options" % context, reader))
	if floor_def.options.size() < 2:
		reader.add_error(context, "un étage doit laisser le choix (2 aménagements au moins)")
	return floor_def


func find(id: StringName) -> TowerOptionDef:
	for option: TowerOptionDef in options:
		if option.id == id:
			return option
	return null
