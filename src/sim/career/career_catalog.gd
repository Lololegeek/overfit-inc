class_name CareerCatalog
extends RefCounted
## Titres de fin de partie (data/careers.json), du plus rare au plus courant.
## Le premier titre dont les conditions sont remplies l'emporte ; le titre par
## défaut va à tout le monde.

const DEFAULT_PATH: String = "res://data/careers.json"
const ROOT_KEY: String = "careers"

var titles: Array[CareerTitle] = []
var fallback: CareerTitle = CareerTitle.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> CareerCatalog:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> CareerCatalog:
	var catalog: CareerCatalog = CareerCatalog.new()
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "titles", context):
		var def: CareerTitle = CareerTitle.from_dict(record, "%s.titles" % context, reader)
		if ids.has(def.id):
			reader.add_error(context, "titre en double « %s »" % def.id)
		ids[def.id] = true
		catalog.titles.append(def)
	var raw_fallback: Variant = data.get("fallback")
	if raw_fallback is Dictionary:
		catalog.fallback = CareerTitle.from_dict(raw_fallback as Dictionary, context + ".fallback", reader)
	else:
		reader.add_error(context, "« fallback » manquant")
	return catalog


func title_for(company: Company) -> CareerTitle:
	for def: CareerTitle in titles:
		if def.matches(company):
			return def
	return fallback
