class_name ConsumerIncident
extends RefCounted
## Bêtise possible d'un assistant ou d'un gadget vendu au public
## (data/consumer.json) : de l'argent perdu, de la réputation, des abonnés qui
## partent, du stock rappelé, ou un coup de hype quand le hasard est gentil.

const CASH: StringName = &"cash"
const REPUTATION: StringName = &"reputation"
const USERS: StringName = &"users"
const RECALL: StringName = &"recall"
const HYPE: StringName = &"hype"
const EFFECTS: Array[StringName] = [CASH, REPUTATION, USERS, RECALL, HYPE]

var effect: StringName
var value: float
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ConsumerIncident:
	var incident: ConsumerIncident = ConsumerIncident.new()
	incident.effect = StringName(reader.read_string(data, "effect", context))
	if not EFFECTS.has(incident.effect):
		reader.add_error(context, "effet inconnu « %s »" % incident.effect)
	incident.value = reader.read_float(data, "value", context)
	incident.lines = reader.read_string_list(data, "lines", context)
	return incident


static func read_list(data: Dictionary, context: String, reader: DataReader) -> Array[ConsumerIncident]:
	var result: Array[ConsumerIncident] = []
	for record: Dictionary in reader.read_records(data, "incidents", context):
		result.append(from_dict(record, context + ".incidents", reader))
	return result
