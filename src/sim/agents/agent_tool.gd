class_name AgentTool
extends RefCounted
## Outil qu'on peut confier à un agent (data/agents.json) : il travaille mieux
## avec, mais chaque outil ouvre ses propres bêtises.

var id: StringName
var name: String
## Rendement en plus (0,2 = +20 %).
var bonus: float
var daily_cents: int
var incidents: Array[AgentIncident] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AgentTool:
	var tool: AgentTool = AgentTool.new()
	tool.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, tool.id]
	tool.name = reader.read_string(data, "name", own)
	tool.bonus = reader.read_float(data, "bonus", own, 0.0, 5.0)
	tool.daily_cents = roundi(reader.read_float(data, "daily_eur", own, 0.0) * Provider.CENTS_PER_EURO)
	tool.incidents = AgentIncident.list_from(data, own, reader)
	return tool
