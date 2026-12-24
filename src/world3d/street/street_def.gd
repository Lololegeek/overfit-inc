class_name StreetDef
extends RefCounted
## La rue du garage (data/street.json) : une route, des trottoirs, des
## bâtiments (le garage, les lieux, les boutiques), une voiture, des décors et
## des choses absurdes à regarder.

const DEFAULT_PATH: String = "res://data/street.json"
const ROOT_KEY: String = "street"

## Taille du sol (x, z).
var ground_size: Vector2
var road_length: float
var road_width: float
var sidewalk_width: float
var ground_color: Color
## Limites de promenade : x min, x max, z min, z max.
var bounds: Rect2
var car_position: Vector3
var car_rotation: float
var car_color: Color
var buildings: Array[BuildingDef] = []
var placements: Array[Placement] = []
## Petits commerces fermés des immeubles mitoyens, servis à tour de rôle.
var infill_shops: Array[InfillShopDef] = []
var signs: Array[SignDef] = []
var talks: Array[TalkDef] = []
## Passants posés dans la rue.
var people: Array[PersonDef] = []
## Sols posés sur l'herbe (place pavée, allées de gravier) : sorte de surface
## (SurfaceLibrary) et rectangle (x, z) occupé. Dans les données : centre
## [x, 0, z] et taille [largeur, 0, profondeur].
var areas: Array[Area] = []


## Un sol posé sur l'herbe.
class Area:
	var surface: StringName
	var rect: Rect2


static func load_file(reader: DataReader, props: PropCatalog, path: String = DEFAULT_PATH) -> StreetDef:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader, props)


static func from_dict(data: Dictionary, context: String, reader: DataReader, props: PropCatalog) -> StreetDef:
	var street: StreetDef = StreetDef.new()
	var ground: Vector3 = KitReader.vec3(data, "ground", context, reader, Vector3(200, 0, 100))
	street.ground_size = Vector2(ground.x, ground.z)
	street.road_length = reader.read_float(data, "road_length", context, 10.0, 2000.0)
	street.road_width = reader.read_float(data, "road_width", context, 3.0, 40.0)
	street.sidewalk_width = reader.read_float(data, "sidewalk_width", context, 0.5, 20.0)
	street.ground_color = KitReader.color(data, "ground_color", context, reader, Color(0.3, 0.45, 0.25))
	var limits: Vector3 = KitReader.vec3(data, "bounds", context, reader, Vector3(90, 25, 30))
	street.bounds = Rect2(-limits.x, -limits.y, limits.x * 2.0, limits.y + limits.z)
	var car: Dictionary = data.get("car", {}) if data.get("car") is Dictionary else {}
	street.car_position = KitReader.vec3(car, "pos", "%s.car" % context, reader)
	street.car_rotation = reader.read_optional_float(car, "rot", "%s.car" % context, 0.0, -360.0, 360.0)
	street.car_color = KitReader.color(car, "color", "%s.car" % context, reader, Color(0.43, 0.16, 0.85))
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "buildings", context):
		var building: BuildingDef = BuildingDef.from_dict(record, "%s.buildings" % context, reader)
		for prop_id: StringName in building.prop_ids():
			if props != null and props.find(prop_id) == null:
				reader.add_error("%s.buildings.%s" % [context, building.id], "décor inconnu « %s »" % prop_id)
		if ids.has(building.id):
			reader.add_error(context, "bâtiment en double « %s »" % building.id)
		ids[building.id] = true
		street.buildings.append(building)
	if street.find_kind(&"garage").is_empty():
		reader.add_error(context, "la rue doit avoir le garage")
	if data.has("infill_shops"):
		for record: Dictionary in reader.read_records(data, "infill_shops", context):
			street.infill_shops.append(InfillShopDef.from_dict(record, "%s.infill_shops" % context, reader, props))
	for record: Dictionary in reader.read_records(data, "props", context):
		street.placements.append(Placement.from_dict(record, "%s.props" % context, reader, props))
	for record: Dictionary in reader.read_records(data, "signs", context):
		street.signs.append(SignDef.from_dict(record, "%s.signs" % context, reader))
	for record: Dictionary in reader.read_records(data, "talks", context):
		street.talks.append(TalkDef.from_dict(record, "%s.talks" % context, reader))
	street.people = PersonDef.read_list(data, context, reader)
	for record: Dictionary in reader.read_records(data, "areas", context):
		var area: Area = Area.new()
		area.surface = StringName(reader.read_string(record, "surface", "%s.areas" % context))
		if not SurfaceLibrary.has(area.surface):
			reader.add_error("%s.areas" % context, "surface inconnue « %s »" % area.surface)
		var center: Vector3 = KitReader.vec3(record, "pos", "%s.areas" % context, reader)
		var size: Vector3 = KitReader.vec3(record, "size", "%s.areas" % context, reader, Vector3.ONE)
		area.rect = Rect2(Vector2(center.x - size.x * 0.5, center.z - size.z * 0.5), Vector2(size.x, size.z))
		street.areas.append(area)
	return street


## Tous les personnages de la rue, dehors et dans les bâtiments.
func all_people() -> Array[PersonDef]:
	var result: Array[PersonDef] = people.duplicate()
	for building: BuildingDef in buildings:
		result.append_array(building.people)
	return result


func find_kind(kind: StringName) -> Array[BuildingDef]:
	var result: Array[BuildingDef] = []
	for building: BuildingDef in buildings:
		if building.kind == kind:
			result.append(building)
	return result


func find_ref(kind: StringName, ref: StringName) -> BuildingDef:
	for building: BuildingDef in buildings:
		if building.kind == kind and building.ref == ref:
			return building
	return null
