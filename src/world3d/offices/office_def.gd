class_name OfficeDef
extends RefCounted
## Intérieur d'un lieu (data/offices.json) : taille de la pièce, couleurs,
## place du PC et de la porte, décors, textes et objets drôles à viser.
## La porte est toujours sur le mur de devant (côté +z), le PC regarde vers -z.

var site_id: StringName
var size: Vector3
var floor_color: Color
var wall_color: Color
var ceiling_color: Color
var light_color: Color
var light_energy: float
## Fenêtres lumineuses sur les murs de côté (couleur du ciel ou de l'eau).
var window_color: Color
var computer_position: Vector3
var computer_rotation: float
var door_x: float
var placements: Array[Placement] = []
var signs: Array[SignDef] = []
var talks: Array[TalkDef] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader, props: PropCatalog) -> OfficeDef:
	var office: OfficeDef = OfficeDef.new()
	office.site_id = StringName(reader.read_string(data, "site", context))
	var own: String = "%s.%s" % [context, office.site_id]
	office.size = KitReader.vec3(data, "size", own, reader, Vector3(10, 3, 8))
	if office.size.x < 4.0 or office.size.y < 2.2 or office.size.z < 4.0:
		reader.add_error(own, "la pièce est trop petite (au moins 4 × 2,2 × 4 m)")
	office.floor_color = KitReader.color(data, "floor", own, reader, Color(0.5, 0.5, 0.5))
	office.wall_color = KitReader.color(data, "wall", own, reader, Color(0.8, 0.8, 0.8))
	office.ceiling_color = KitReader.color(data, "ceiling", own, reader, Color(0.9, 0.9, 0.9))
	office.light_color = KitReader.color(data, "light", own, reader, Color(1, 0.95, 0.85))
	office.light_energy = reader.read_optional_float(data, "light_energy", own, 1.2, 0.0, 10.0)
	office.window_color = KitReader.color(data, "window", own, reader, Color(0.55, 0.8, 1.0))
	var computer: Dictionary = data.get("computer", {}) if data.get("computer") is Dictionary else {}
	office.computer_position = KitReader.vec3(computer, "pos", "%s.computer" % own, reader)
	office.computer_rotation = reader.read_optional_float(computer, "rot", own, 0.0, -360.0, 360.0)
	office.door_x = reader.read_optional_float(data, "door_x", own, 0.0)
	if absf(office.door_x) > office.size.x * 0.5 - 0.8:
		reader.add_error(own, "la porte sort du mur")
	for record: Dictionary in _records(data, "props", own, reader):
		office.placements.append(Placement.from_dict(record, "%s.props" % own, reader, props))
	for record: Dictionary in _records(data, "signs", own, reader):
		office.signs.append(SignDef.from_dict(record, "%s.signs" % own, reader))
	for record: Dictionary in _records(data, "talks", own, reader):
		office.talks.append(TalkDef.from_dict(record, "%s.talks" % own, reader))
	return office


## Point d'arrivée : juste devant la porte, en regardant vers le fond.
func spawn_position() -> Vector3:
	return Vector3(door_x, 0.05, size.z * 0.5 - 1.2)


static func _records(data: Dictionary, key: String, context: String, reader: DataReader) -> Array[Dictionary]:
	if not data.has(key):
		return []
	return reader.read_records(data, key, context)
