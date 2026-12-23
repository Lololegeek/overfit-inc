class_name AgentAutonomy
extends RefCounted
## Niveau d'autonomie d'un agent (data/agents.json) : plus il est libre, plus il
## abat de travail, et plus il fait de bêtises.

var id: StringName
var name: String
var description: String
var output: float
var risk: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AgentAutonomy:
	var level: AgentAutonomy = AgentAutonomy.new()
	level.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, level.id]
	level.name = reader.read_string(data, "name", own)
	level.description = reader.read_string(data, "description", own)
	level.output = reader.read_float(data, "output", own, 0.0, 10.0)
	level.risk = reader.read_float(data, "risk", own, 0.0, 10.0)
	return level
