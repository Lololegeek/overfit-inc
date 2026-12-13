class_name OfficeCatalog
extends RefCounted
## Intérieurs des lieux achetables (data/offices.json), par lieu.

const DEFAULT_PATH: String = "res://data/offices.json"
const ROOT_KEY: String = "offices"

var _offices: Dictionary[StringName, OfficeDef] = {}
var _order: Array[StringName] = []


static func load_file(reader: DataReader, props: PropCatalog, path: String = DEFAULT_PATH) -> OfficeCatalog:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader, props)


static func from_dict(data: Dictionary, context: String, reader: DataReader, props: PropCatalog) -> OfficeCatalog:
	var catalog: OfficeCatalog = OfficeCatalog.new()
	for record: Dictionary in reader.read_records(data, "offices", context):
		var office: OfficeDef = OfficeDef.from_dict(record, "%s.offices" % context, reader, props)
		if catalog._offices.has(office.site_id):
			reader.add_error(context, "intérieur en double « %s »" % office.site_id)
		catalog._offices[office.site_id] = office
		catalog._order.append(office.site_id)
	return catalog


func find(site_id: StringName) -> OfficeDef:
	return _offices.get(site_id)


func site_ids() -> Array[StringName]:
	return _order.duplicate()
