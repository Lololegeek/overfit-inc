class_name PersonDef
extends RefCounted
## Un personnage posé dans le monde : qui (une allure de data/people.json), où,
## tourné de combien, ce qu'il fait (une animation) et ce qu'il répond si on
## lui parle.

const DEFAULT_ANIMATION: StringName = &"Idle"
const DEFAULT_PROMPT: String = "Parler"

var look: StringName
var position: Vector3
var rotation_y: float = 0.0
var animation: StringName = DEFAULT_ANIMATION
var prompt: String = DEFAULT_PROMPT
## Répliques quand on lui parle (aucune : on ne peut pas lui parler).
var lines: PackedStringArray = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PersonDef:
	var person: PersonDef = PersonDef.new()
	person.look = StringName(reader.read_string(data, "look", context))
	var own: String = "%s.%s" % [context, person.look]
	person.position = KitReader.vec3(data, "pos", own, reader)
	person.rotation_y = reader.read_optional_float(data, "rot", own, 0.0, -360.0, 360.0)
	person.animation = StringName(reader.read_optional_string(data, "anim", own, DEFAULT_ANIMATION))
	if not PersonLook.ANIMATIONS.has(person.animation):
		reader.add_error(own, "animation inconnue « %s »" % person.animation)
	person.prompt = reader.read_optional_string(data, "prompt", own, DEFAULT_PROMPT)
	if data.has("lines"):
		person.lines = reader.read_string_list(data, "lines", own)
	return person


## Lit une liste « people » facultative.
static func read_list(data: Dictionary, context: String, reader: DataReader) -> Array[PersonDef]:
	var result: Array[PersonDef] = []
	if not data.has("people"):
		return result
	for record: Dictionary in reader.read_records(data, "people", context):
		result.append(from_dict(record, "%s.people" % context, reader))
	return result
