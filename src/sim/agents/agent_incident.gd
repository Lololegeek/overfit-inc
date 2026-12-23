class_name AgentIncident
extends RefCounted
## Bêtise possible d'un agent IA (data/agents.json), liée à son rôle ou à un
## outil qu'on lui a donné : de l'argent perdu ou de la réputation.

const CASH: StringName = &"cash"
const REPUTATION: StringName = &"reputation"
const EFFECTS: Array[StringName] = [CASH, REPUTATION]

var effect: StringName
var value: float
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AgentIncident:
	var incident: AgentIncident = AgentIncident.new()
	incident.effect = StringName(reader.read_string(data, "effect", context))
	if not EFFECTS.has(incident.effect):
		reader.add_error(context, "effet d'agent inconnu « %s »" % incident.effect)
	incident.value = reader.read_float(data, "value", context)
	incident.lines = reader.read_string_list(data, "lines", context)
	return incident


static func list_from(data: Dictionary, context: String, reader: DataReader) -> Array[AgentIncident]:
	var result: Array[AgentIncident] = []
	for record: Dictionary in reader.read_records(data, "incidents", context):
		result.append(from_dict(record, "%s.incidents" % context, reader))
	return result
