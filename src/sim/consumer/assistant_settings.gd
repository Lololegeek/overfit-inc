class_name AssistantSettings
extends RefCounted
## Réglages des assistants IA vendus au public (data/consumer.json, « assistants »).

var min_tier: int = 1
var max_assistants: int = 4
var launch_cents: int = 0
var reference_price_cents: int = 1200
var price_steps_cents: Array[int] = []
var default_price_cents: int = 1000
var base_signups: float = 35.0
var market_size: float = 4000.0
var tier_growth: float = 2.0
var price_elasticity: float = 1.3
var churn: float = 0.012
var failure_churn: float = 0.18
var messages_per_user: float = 30.0
var messages_per_slot: int = 1500
var prompt_tokens: int = 1500
var output_tokens: int = 300
var min_stream_tps: float = 8.0
var max_response_s: float = 30.0
var failure_reputation: float = -0.4
var incident_chance: float = 0.05
var names: PackedStringArray
var stories: PackedStringArray
var personas: Array[AssistantPersona] = []
var skills: Array[AssistantSkill] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AssistantSettings:
	var settings: AssistantSettings = AssistantSettings.new()
	settings.min_tier = reader.read_int(data, "min_tier", context, 0, 20)
	settings.max_assistants = reader.read_int(data, "max_assistants", context, 1, 50)
	settings.launch_cents = roundi(reader.read_float(data, "launch_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	settings.reference_price_cents = roundi(reader.read_float(data, "reference_price_eur", context, 0.1) * Provider.CENTS_PER_EURO)
	for price: float in reader.read_number_list(data, "price_steps_eur", context, 0.0):
		settings.price_steps_cents.append(roundi(price * Provider.CENTS_PER_EURO))
	settings.default_price_cents = roundi(reader.read_float(data, "default_price_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	settings.base_signups = reader.read_float(data, "base_signups", context, 0.0)
	settings.market_size = reader.read_float(data, "market_size", context, 1.0)
	settings.tier_growth = reader.read_float(data, "tier_growth", context, 0.0)
	settings.price_elasticity = reader.read_float(data, "price_elasticity", context, 0.0)
	settings.churn = reader.read_float(data, "churn", context, 0.0, 1.0)
	settings.failure_churn = reader.read_float(data, "failure_churn", context, 0.0, 1.0)
	settings.messages_per_user = reader.read_float(data, "messages_per_user", context, 0.0)
	settings.messages_per_slot = reader.read_int(data, "messages_per_slot", context, 1, 10_000_000)
	settings.prompt_tokens = reader.read_int(data, "prompt_tokens", context, 1, 1_000_000)
	settings.output_tokens = reader.read_int(data, "output_tokens", context, 1, 1_000_000)
	settings.min_stream_tps = reader.read_float(data, "min_stream_tps", context, 0.0)
	settings.max_response_s = reader.read_float(data, "max_response_s", context, 1.0)
	settings.failure_reputation = reader.read_float(data, "failure_reputation", context)
	settings.incident_chance = reader.read_float(data, "incident_chance", context, 0.0, 1.0)
	settings.names = reader.read_string_list(data, "names", context)
	settings.stories = reader.read_string_list(data, "stories", context)
	for record: Dictionary in reader.read_records(data, "personas", context):
		settings.personas.append(AssistantPersona.from_dict(record, context + ".personas", reader))
	for record: Dictionary in reader.read_records(data, "skills", context):
		settings.skills.append(AssistantSkill.from_dict(record, context + ".skills", reader))
	return settings


## Tokens gardés en mémoire par requête simultanée.
func tokens_per_message() -> int:
	return prompt_tokens + output_tokens


func find_persona(id: StringName) -> AssistantPersona:
	for persona: AssistantPersona in personas:
		if persona.id == id:
			return persona
	return null


func find_skill(id: StringName) -> AssistantSkill:
	for skill: AssistantSkill in skills:
		if skill.id == id:
			return skill
	return null
