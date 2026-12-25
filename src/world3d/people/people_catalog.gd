class_name PeopleCatalog
extends RefCounted
## Les allures des personnages (data/people.json), par identifiant.

const DEFAULT_PATH: String = "res://data/people.json"
const ROOT_KEY: String = "people"

var _looks: Dictionary[StringName, PersonLook] = {}
## Le gag des gens qui tombent des toits.
var falls: RoofFallDef
## Les passants des trottoirs.
var walkers: WalkerDef
## Ce que les gens et les robots répondent aux gestes du joueur (ReactionCatalog).
var reactions: ReactionCatalog


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> PeopleCatalog:
	var catalog: PeopleCatalog = from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)
	catalog.reactions = ReactionCatalog.load_file(reader)
	return catalog


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PeopleCatalog:
	var catalog: PeopleCatalog = PeopleCatalog.new()
	for record: Dictionary in reader.read_records(data, "looks", context):
		var look: PersonLook = PersonLook.from_dict(record, "%s.looks" % context, reader)
		if catalog._looks.has(look.id):
			reader.add_error(context, "allure en double « %s »" % look.id)
		catalog._looks[look.id] = look
	var raw: Variant = data.get("roof_falls")
	if raw is Dictionary:
		catalog.falls = RoofFallDef.from_dict(raw as Dictionary, "%s.roof_falls" % context, reader)
		for id: StringName in catalog.falls.looks:
			if catalog.find(id) == null:
				reader.add_error("%s.roof_falls" % context, "allure inconnue « %s »" % id)
	else:
		reader.add_error(context, "« roof_falls » manquant")
	var walking: Variant = data.get("walkers")
	if walking is Dictionary:
		catalog.walkers = WalkerDef.from_dict(walking as Dictionary, "%s.walkers" % context, reader)
		for id: StringName in catalog.walkers.looks:
			if catalog.find(id) == null:
				reader.add_error("%s.walkers" % context, "allure inconnue « %s »" % id)
		var courier: CourierDef = catalog.walkers.courier
		if courier.count > 0 and catalog.find(courier.look) == null:
			reader.add_error("%s.walkers.courier" % context, "allure inconnue « %s »" % courier.look)
	else:
		reader.add_error(context, "« walkers » manquant")
	return catalog


func find(id: StringName) -> PersonLook:
	return _looks.get(id)


func size() -> int:
	return _looks.size()


func ids() -> Array[StringName]:
	return _looks.keys()


## Note une erreur pour chaque personnage dont l'allure n'existe pas.
func check(people: Array[PersonDef], context: String, reader: DataReader) -> void:
	for person: PersonDef in people:
		if find(person.look) == null:
			reader.add_error(context, "allure inconnue « %s »" % person.look)
