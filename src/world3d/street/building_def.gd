class_name BuildingDef
extends RefCounted
## Bâtiment de la rue (data/street.json). Sa façade (et sa porte) regarde vers
## +z de son repère ; `rot` le tourne vers la route.
## Sortes : garage (chez soi), site (un lieu achetable), shop (une boutique
## bancale), decor (un immeuble pour faire joli).

const KINDS: Array[StringName] = [&"garage", &"site", &"shop", &"decor"]

var id: StringName
var kind: StringName
## Lieu ou boutique liés au bâtiment.
var ref: StringName
var position: Vector3
var size: Vector3
var rotation_y: float
var color: Color
var accent: Color
var sign_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> BuildingDef:
	var building: BuildingDef = BuildingDef.new()
	building.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, building.id]
	building.kind = StringName(reader.read_string(data, "kind", own))
	if not KINDS.has(building.kind):
		reader.add_error(own, "sorte de bâtiment inconnue « %s »" % building.kind)
	building.ref = StringName(reader.read_optional_string(data, "ref", own))
	if (building.kind == &"site" or building.kind == &"shop") and building.ref.is_empty():
		reader.add_error(own, "un lieu ou une boutique a besoin de « ref »")
	building.position = KitReader.vec3(data, "pos", own, reader)
	building.size = KitReader.vec3(data, "size", own, reader, Vector3(8, 6, 8))
	building.rotation_y = reader.read_optional_float(data, "rot", own, 0.0, -360.0, 360.0)
	building.color = KitReader.color(data, "color", own, reader, Color(0.7, 0.68, 0.62))
	building.accent = KitReader.color(data, "accent", own, reader, Color(0.9, 0.5, 0.2))
	building.sign_text = reader.read_optional_string(data, "sign", own)
	return building


## Point devant la porte, côté rue, dans le repère du monde de la rue.
func door_front() -> Vector3:
	return position + Basis(Vector3.UP, deg_to_rad(rotation_y)) * Vector3(0.0, 0.0, size.z * 0.5 + 1.4)
