class_name TrainingFocus
extends RefCounted
## Spécialité d'un entraînement : une catégorie de benchs qui reçoit un bonus
## de perte, ou aucune pour un modèle généraliste.

var id: StringName
var name: String
## Catégorie de bench visée (vide = généraliste).
var category: StringName
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TrainingFocus:
	var focus: TrainingFocus = TrainingFocus.new()
	focus.id = StringName(reader.read_string(data, "id", context))
	focus.name = reader.read_string(data, "name", context)
	focus.category = StringName(reader.read_optional_string(data, "category", context))
	focus.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	return focus


func is_general() -> bool:
	return category == &""
