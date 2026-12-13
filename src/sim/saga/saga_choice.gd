class_name SagaChoice
extends RefCounted
## Une réponse possible à un chapitre de la saga, avec ce qu'elle déclenche.

var id: StringName
var label: String
var reply: String
var cash_cents: int
var reputation: float
## Facteur sur les pannes de l'hébergeur de la saga, pendant `outage_days` jours.
var outage_factor: float
var outage_days: int
var flag: StringName
## Embauche le personnage de la saga.
var hire: bool


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> SagaChoice:
	var choice: SagaChoice = SagaChoice.new()
	choice.id = StringName(reader.read_string(data, "id", context))
	choice.label = reader.read_string(data, "label", context)
	choice.reply = reader.read_string(data, "reply", context)
	choice.cash_cents = roundi(reader.read_optional_float(data, "cash_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	choice.reputation = reader.read_optional_float(data, "reputation", context, 0.0, -20.0, 20.0)
	choice.outage_factor = reader.read_optional_float(data, "outage_factor", context, 1.0, 0.0, 5.0)
	choice.outage_days = reader.read_int(data, "outage_days", context, 0, 365) if data.has("outage_days") else 0
	choice.flag = StringName(reader.read_optional_string(data, "flag", context))
	choice.hire = reader.read_optional_bool(data, "hire", context, false)
	return choice
