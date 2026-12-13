class_name PropCatalog
extends RefCounted
## Tous les décors 3D (data/props.json), par identifiant.

const DEFAULT_PATH: String = "res://data/props.json"
const ROOT_KEY: String = "props"

var _props: Dictionary[StringName, PropDef] = {}


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> PropCatalog:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PropCatalog:
	var catalog: PropCatalog = PropCatalog.new()
	for record: Dictionary in reader.read_records(data, "props", context):
		var prop: PropDef = PropDef.from_dict(record, "%s.props" % context, reader)
		if catalog._props.has(prop.id):
			reader.add_error(context, "décor en double « %s »" % prop.id)
		catalog._props[prop.id] = prop
	for prop: PropDef in catalog._props.values():
		if not prop.far.is_empty() and not catalog._props.has(prop.far):
			reader.add_error(context, "version de loin inconnue « %s » pour « %s »" % [prop.far, prop.id])
	return catalog


func find(id: StringName) -> PropDef:
	return _props.get(id)


func size() -> int:
	return _props.size()


func ids() -> Array[StringName]:
	return _props.keys()
