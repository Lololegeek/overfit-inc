class_name ConsumerAssistant
extends RefCounted
## Un assistant IA vendu au public par le joueur : un nom de marque, un
## caractère, des compétences, un prix mensuel et la machine qui le fait
## tourner. Garde ses abonnés et le bilan de sa dernière journée.

var id: int
var name: String
var persona_id: StringName
var skills: Array[StringName] = []
var deployment_id: StringName
var price_cents: int
var online: bool = true
var users: float = 0.0
var load_slots: int = 0
var last_signups: int = 0
var last_departures: int = 0
var last_revenue_cents: int = 0
var last_fair_cents: float = 0.0
var last_status: String = "Tout juste lancé"
var earned_cents: int = 0
var incidents: int = 0
var users_history: Array[float] = []


func daily_revenue_cents() -> int:
	return roundi(users * price_cents / ChatService.DAYS_PER_MONTH) if online else 0


func has_skill(skill_id: StringName) -> bool:
	return skills.has(skill_id)


func to_dict() -> Dictionary:
	var skill_ids: Array[String] = []
	for skill: StringName in skills:
		skill_ids.append(String(skill))
	return {
		"id": id, "name": name, "persona": String(persona_id), "skills": skill_ids,
		"deployment": String(deployment_id), "price_cents": price_cents, "online": online, "users": users,
		"load_slots": load_slots, "last_signups": last_signups, "last_departures": last_departures,
		"last_revenue_cents": last_revenue_cents, "last_fair_cents": last_fair_cents, "last_status": last_status,
		"earned_cents": earned_cents, "incidents": incidents, "users_history": users_history.duplicate(),
	}


static func from_dict(data: Dictionary) -> ConsumerAssistant:
	var assistant: ConsumerAssistant = ConsumerAssistant.new()
	assistant.id = SaveRead.int_of(data, "id")
	assistant.name = SaveRead.text(data, "name", "Assistant")
	assistant.persona_id = SaveRead.id(data, "persona")
	for skill: String in SaveRead.texts(data, "skills"):
		assistant.skills.append(StringName(skill))
	assistant.deployment_id = SaveRead.id(data, "deployment")
	assistant.price_cents = maxi(0, SaveRead.int_of(data, "price_cents"))
	assistant.online = SaveRead.bool_of(data, "online", true)
	assistant.users = maxf(0.0, SaveRead.float_of(data, "users"))
	assistant.load_slots = maxi(0, SaveRead.int_of(data, "load_slots"))
	assistant.last_signups = SaveRead.int_of(data, "last_signups")
	assistant.last_departures = SaveRead.int_of(data, "last_departures")
	assistant.last_revenue_cents = SaveRead.int_of(data, "last_revenue_cents")
	assistant.last_fair_cents = SaveRead.float_of(data, "last_fair_cents")
	assistant.last_status = SaveRead.text(data, "last_status")
	assistant.earned_cents = SaveRead.int_of(data, "earned_cents")
	assistant.incidents = SaveRead.int_of(data, "incidents")
	assistant.users_history = SaveRead.floats(data, "users_history")
	return assistant
