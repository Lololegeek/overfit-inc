class_name DataRecipe
extends RefCounted
## Recette de données d'entraînement (data/training.json) : sa qualité, qui
## multiplie les tokens effectifs, et son prix par millier de milliards de tokens.

var id: StringName
var name: String
var quality: float
var eur_per_t_tokens: float
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> DataRecipe:
	var recipe: DataRecipe = DataRecipe.new()
	recipe.id = StringName(reader.read_string(data, "id", context))
	recipe.name = reader.read_string(data, "name", context)
	recipe.quality = reader.read_float(data, "quality", context, 0.1, 10.0)
	recipe.eur_per_t_tokens = reader.read_float(data, "eur_per_t_tokens", context, 0.0, 1e9)
	recipe.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	return recipe
