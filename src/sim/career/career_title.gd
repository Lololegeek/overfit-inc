class_name CareerTitle
extends RefCounted
## Un titre de fin de partie (data/careers.json) : un surnom drôle qui résume
## la façon de jouer, attribué quand toutes ses conditions sont remplies.

var id: StringName
var title: String
var text: String
var conditions: Array[GoalCondition] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> CareerTitle:
	var def: CareerTitle = CareerTitle.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.title = reader.read_string(data, "title", context)
	def.text = reader.read_string(data, "text", context)
	var raw: Variant = data.get("conditions", [])
	if raw is Array:
		for entry: Variant in raw as Array:
			if entry is Dictionary:
				def.conditions.append(GoalCondition.from_dict(entry as Dictionary, context + ".conditions", reader))
			else:
				reader.add_error(context, "condition invalide")
	else:
		reader.add_error(context, "« conditions » doit être une liste")
	return def


## Vrai si toutes les conditions sont remplies (un titre sans condition va à tout le monde).
func matches(company: Company) -> bool:
	for condition: GoalCondition in conditions:
		if not condition.is_met(company):
			return false
	return true
