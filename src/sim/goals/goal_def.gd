class_name GoalDef
extends RefCounted
## Un objectif de la campagne (data/goals.json), avec sa récompense et le mail
## qui l'annonce.

const CENTS_PER_EURO: int = 100

var id: StringName
var title: String
var description: String
## Où aller et quoi faire, en une ligne, pour les premiers objectifs (HUD).
var how: String = ""
var condition: GoalCondition
var reward_cash_cents: int
var reward_reputation: float
var from_name: String
var from_address: String
var mail_text: String
## Le dernier objectif : l'atteindre gagne la partie.
var victory: bool


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> GoalDef:
	var def: GoalDef = GoalDef.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.title = reader.read_string(data, "title", context)
	def.description = reader.read_string(data, "description", context)
	def.how = reader.read_optional_string(data, "how", context)
	var raw_condition: Variant = data.get("condition")
	if raw_condition is Dictionary:
		def.condition = GoalCondition.from_dict(raw_condition, context + ".condition", reader)
	else:
		reader.add_error(context, "« condition » manquante")
		def.condition = GoalCondition.new()
	def.reward_cash_cents = roundi(reader.read_optional_float(data, "reward_cash_eur", context, 0.0, 0.0) * CENTS_PER_EURO)
	def.reward_reputation = reader.read_optional_float(data, "reward_reputation", context, 0.0, 0.0, 50.0)
	def.from_name = reader.read_string(data, "from_name", context)
	def.from_address = reader.read_string(data, "from_address", context)
	def.mail_text = reader.read_string(data, "mail_text", context)
	def.victory = reader.read_optional_bool(data, "victory", context, false)
	return def


## « 1 500 € et +3 de réputation », ou « rien, à part la gloire ».
func reward_text() -> String:
	var parts: PackedStringArray = []
	if reward_cash_cents > 0:
		parts.append(Money.format(reward_cash_cents))
	if reward_reputation > 0.0:
		parts.append("+%.0f de réputation" % reward_reputation)
	return " et ".join(parts) if not parts.is_empty() else "rien, à part la gloire"
