class_name AgentSettings
extends RefCounted
## Catalogue des agents IA (data/agents.json) : rôles, outils, niveaux
## d'autonomie, et ce que chaque agent pèse sur la machine qui le fait tourner.

const DEFAULT_PATH: String = "res://data/agents.json"
const ROOT_KEY: String = "agents"
## Chance de base qu'un agent fasse une bêtise un jour donné.
const BASE_INCIDENT_CHANCE: float = 0.045

var max_agents: int = 8
## Requêtes simultanées qu'un agent impose à sa machine.
var slots_per_agent: int = 2
var context_tokens: int = 16000
var launch_cents: int = 0
var prompt_tokens: int = 3000
var output_tokens: int = 600
var min_stream_tps: float = 4.0
var max_response_s: float = 90.0
var names: PackedStringArray
var autonomy: Array[AgentAutonomy] = []
var tools: Array[AgentTool] = []
var roles: Array[AgentRole] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> AgentSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AgentSettings:
	var settings: AgentSettings = AgentSettings.new()
	settings.max_agents = reader.read_int(data, "max_agents", context, 1, 100)
	settings.slots_per_agent = reader.read_int(data, "slots_per_agent", context, 0, 64)
	settings.context_tokens = reader.read_int(data, "context_tokens", context, 0, 1_000_000)
	settings.launch_cents = roundi(reader.read_float(data, "launch_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	settings.prompt_tokens = reader.read_int(data, "prompt_tokens", context, 1, 1_000_000)
	settings.output_tokens = reader.read_int(data, "output_tokens", context, 1, 1_000_000)
	settings.min_stream_tps = reader.read_float(data, "min_stream_tps", context, 0.0)
	settings.max_response_s = reader.read_float(data, "max_response_s", context, 1.0)
	settings.names = reader.read_string_list(data, "names", context)
	for record: Dictionary in reader.read_records(data, "autonomy", context):
		settings.autonomy.append(AgentAutonomy.from_dict(record, "%s.autonomy" % context, reader))
	for record: Dictionary in reader.read_records(data, "tools", context):
		settings.tools.append(AgentTool.from_dict(record, "%s.tools" % context, reader))
	for record: Dictionary in reader.read_records(data, "roles", context):
		settings.roles.append(AgentRole.from_dict(record, "%s.roles" % context, reader))
	return settings


func find_role(id: StringName) -> AgentRole:
	for role: AgentRole in roles:
		if role.id == id:
			return role
	return null


func find_tool(id: StringName) -> AgentTool:
	for tool: AgentTool in tools:
		if tool.id == id:
			return tool
	return null


func find_autonomy(id: StringName) -> AgentAutonomy:
	for level: AgentAutonomy in autonomy:
		if level.id == id:
			return level
	return null
