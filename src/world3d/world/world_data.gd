class_name WorldData
extends RefCounted
## Données du monde 3D hors garage : catalogue de décors, intérieurs des lieux
## et la rue. Chargées ensemble, avec toutes les erreurs regroupées.

var props: PropCatalog
var offices: OfficeCatalog
var street: StreetDef
var people: PeopleCatalog
## Objets libres (physiques) du garage et de la rue.
var loose: LooseCatalog
var _errors: Array[String] = []


static func load_all() -> WorldData:
	var reader: DataReader = DataReader.new()
	var data: WorldData = WorldData.new()
	data.props = PropCatalog.load_file(reader)
	data.offices = OfficeCatalog.load_file(reader, data.props)
	data.street = StreetDef.load_file(reader, data.props)
	data.people = PeopleCatalog.load_file(reader)
	data.loose = LooseCatalog.load_file(reader, data.props)
	data.people.check(data.street.all_people(), StreetDef.DEFAULT_PATH, reader)
	data._errors = reader.errors()
	return data


func is_valid() -> bool:
	return _errors.is_empty()


func errors() -> Array[String]:
	return _errors.duplicate()
