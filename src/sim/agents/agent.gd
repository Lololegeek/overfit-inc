class_name Agent
extends RefCounted
## Un agent IA lancé par le joueur : un rôle, une machine qui fait tourner son
## modèle, un niveau d'autonomie et des outils. Garde la trace de sa dernière
## journée (rendement, état) pour l'appli AgentOps.

var id: int
var name: String
var role_id: StringName
var deployment_id: StringName
var autonomy_id: StringName
var tools: Array[StringName] = []
var active: bool = true
## Rendement de la dernière journée (0 = rien fait, 1 = journée normale).
var last_output: float = 0.0
var last_status: String = "Tout juste lancé"
var earned_cents: int = 0
var incidents: int = 0


func to_dict() -> Dictionary:
	var tool_ids: Array[String] = []
	for tool: StringName in tools:
		tool_ids.append(String(tool))
	return {
		"id": id, "name": name, "role": String(role_id), "deployment": String(deployment_id),
		"autonomy": String(autonomy_id), "tools": tool_ids, "active": active, "last_output": last_output,
		"last_status": last_status, "earned_cents": earned_cents, "incidents": incidents,
	}


static func from_dict(data: Dictionary) -> Agent:
	var agent: Agent = Agent.new()
	agent.id = SaveRead.int_of(data, "id")
	agent.name = SaveRead.text(data, "name", "Agent")
	agent.role_id = SaveRead.id(data, "role")
	agent.deployment_id = SaveRead.id(data, "deployment")
	agent.autonomy_id = SaveRead.id(data, "autonomy")
	for tool: String in SaveRead.texts(data, "tools"):
		agent.tools.append(StringName(tool))
	agent.active = SaveRead.bool_of(data, "active", true)
	agent.last_output = SaveRead.float_of(data, "last_output")
	agent.last_status = SaveRead.text(data, "last_status")
	agent.earned_cents = SaveRead.int_of(data, "earned_cents")
	agent.incidents = SaveRead.int_of(data, "incidents")
	return agent
