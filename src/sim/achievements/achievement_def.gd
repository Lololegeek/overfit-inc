class_name AchievementDef
extends RefCounted
## Un trophée (data/achievements.json) : un petit succès drôle, hors campagne,
## avec la même sorte de condition que les objectifs. Un trophée secret garde
## son nom et sa description cachés tant qu'il n'est pas débloqué.

var id: StringName
var name: String
var description: String
var condition: GoalCondition
var secret: bool


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AchievementDef:
	var def: AchievementDef = AchievementDef.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.name = reader.read_string(data, "name", context)
	def.description = reader.read_string(data, "description", context)
	var raw_condition: Variant = data.get("condition")
	if raw_condition is Dictionary:
		def.condition = GoalCondition.from_dict(raw_condition, context + ".condition", reader)
	else:
		reader.add_error(context, "« condition » manquante")
		def.condition = GoalCondition.new()
	def.secret = reader.read_optional_bool(data, "secret", context, false)
	return def
