class_name ModelSpec
extends RefCounted
## Description d'un modèle de langage (catalogue data/open_weight_models.json).

enum Architecture { DENSE, MOE }

const ARCHITECTURES: Dictionary[String, int] = {
	"dense": Architecture.DENSE,
	"moe": Architecture.MOE,
}

var id: StringName
var name: String
var publisher: String
var family: String
var architecture: Architecture
## Paramètres totaux, en milliards : ils fixent la VRAM des poids.
var params_b: float
## Paramètres annoncés par l'éditeur, en milliards (égal à params_b pour un modèle
## honnête ; les éditeurs bancals gonflent le chiffre).
var advertised_params_b: float
## Paramètres actifs par token, en milliards (égal à params_b pour un modèle dense) :
## ils fixent la vitesse de génération.
var active_params_b: float
var context_length: int
## Données d'entraînement, en milliers de milliards de tokens.
var training_tokens_t: float
## Multiplicateur des données effectives : 1.0 = qualité moyenne.
var data_quality: float
## Taille du cache KV par token de contexte, en Ko (FP16).
var kv_kb_per_token: float
var license: String
var open_weights: bool
## Bonus de perte par catégorie de bench (positif = meilleur dans ce domaine).
var skills: Dictionary[StringName, float] = {}
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ModelSpec:
	var model: ModelSpec = ModelSpec.new()
	model.id = StringName(reader.read_string(data, "id", context))
	model.name = reader.read_string(data, "name", context)
	model.publisher = reader.read_string(data, "publisher", context)
	model.family = reader.read_optional_string(data, "family", context, model.name)
	var architecture_name: String = reader.read_string(data, "architecture", context)
	if ARCHITECTURES.has(architecture_name):
		model.architecture = ARCHITECTURES[architecture_name] as Architecture
	elif not architecture_name.is_empty():
		reader.add_error(context, "architecture inconnue « %s »" % architecture_name)
	model.params_b = reader.read_float(data, "params_b", context, 0.01, 100_000.0)
	model.active_params_b = reader.read_optional_float(data, "active_params_b", context, model.params_b, 0.01, 100_000.0)
	model.context_length = reader.read_int(data, "context_length", context, 512, 100_000_000)
	model.training_tokens_t = reader.read_float(data, "training_tokens_t", context, 0.001, 10_000.0)
	model.data_quality = reader.read_optional_float(data, "data_quality", context, 1.0, 0.1, 10.0)
	model.kv_kb_per_token = reader.read_float(data, "kv_kb_per_token", context, 1.0, 100_000.0)
	model.license = reader.read_string(data, "license", context)
	model.open_weights = reader.read_optional_bool(data, "open_weights", context, true)
	model.skills = reader.read_optional_float_map(data, "skills", context)
	model.advertised_params_b = reader.read_optional_float(data, "advertised_params_b", context, model.params_b, 0.01, 100_000.0)
	model.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	if model.advertised_params_b < model.params_b:
		reader.add_error(context, "les paramètres annoncés ne peuvent pas être inférieurs aux paramètres réels")
	_validate_architecture(model, context, reader)
	return model


## Vrai si l'éditeur annonce plus de paramètres que le modèle n'en a (modèle bancal).
func is_mislabeled() -> bool:
	return advertised_params_b > params_b


## Bonus de perte pour une catégorie de bench (0 si le modèle n'y est pas spécialisé).
func skill_bonus(category: StringName) -> float:
	return skills.get(category, 0.0)


func is_moe() -> bool:
	return architecture == Architecture.MOE


static func _validate_architecture(model: ModelSpec, context: String, reader: DataReader) -> void:
	if model.active_params_b > model.params_b:
		reader.add_error(context, "les paramètres actifs dépassent les paramètres totaux")
	if model.architecture == Architecture.DENSE and model.active_params_b != model.params_b:
		reader.add_error(context, "un modèle dense active tous ses paramètres")
	if model.architecture == Architecture.MOE and model.active_params_b >= model.params_b:
		reader.add_error(context, "un modèle MoE doit activer moins de paramètres qu'il n'en a")
