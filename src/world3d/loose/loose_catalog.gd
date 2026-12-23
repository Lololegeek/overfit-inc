class_name LooseCatalog
extends RefCounted
## Objets libres par zone (data/loose_props.json) : garage et rue.

const DEFAULT_PATH: String = "res://data/loose_props.json"
const ROOT_KEY: String = "loose"

var garage: Array[LooseDef] = []
var street: Array[LooseDef] = []


static func load_file(reader: DataReader, props: PropCatalog, path: String = DEFAULT_PATH) -> LooseCatalog:
	var data: Dictionary = DataReader.settings_root(path, ROOT_KEY, reader)
	var catalog: LooseCatalog = LooseCatalog.new()
	for record: Dictionary in reader.read_records(data, "garage", path):
		catalog.garage.append(LooseDef.from_dict(record, "%s.garage" % path, reader, props))
	for record: Dictionary in reader.read_records(data, "street", path):
		catalog.street.append(LooseDef.from_dict(record, "%s.street" % path, reader, props))
	return catalog
