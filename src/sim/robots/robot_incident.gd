class_name RobotIncident
extends RefCounted
## Bêtise possible d'un robot au travail (data/robots.json) : une chance par
## jour, plus forte quand son cerveau est trop faible pour le métier.

const CASH: StringName = &"cash"
const REPUTATION: StringName = &"reputation"
const LOSE_ROBOT: StringName = &"lose_robot"
const EFFECTS: Array[StringName] = [CASH, REPUTATION, LOSE_ROBOT]

var chance: float
var effect: StringName
var value: float
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RobotIncident:
	var incident: RobotIncident = RobotIncident.new()
	incident.chance = reader.read_float(data, "chance", context, 0.0, 1.0)
	incident.effect = StringName(reader.read_string(data, "effect", context))
	if not EFFECTS.has(incident.effect):
		reader.add_error(context, "effet de robot inconnu « %s »" % incident.effect)
	incident.value = reader.read_float(data, "value", context)
	incident.lines = reader.read_string_list(data, "lines", context)
	return incident
