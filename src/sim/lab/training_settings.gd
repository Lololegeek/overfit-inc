class_name TrainingSettings
extends RefCounted
## Réglages du labo d'entraînement (data/training.json) : tailles et volumes
## proposés, recettes de données, spécialités, grappes de calcul et textes.

const DEFAULT_PATH: String = "res://data/training.json"
const ROOT_KEY: String = "training"

var max_days: int
var scratch_params_b: Array[float] = []
var scratch_tokens_t: Array[float] = []
var fine_tune_tokens_t: Array[float] = []
var scratch_context_length: int
## Cache KV d'un modèle maison : ce coefficient × √(milliards de paramètres), en Ko par token.
var scratch_kv_kb_per_sqrt_b: float
var focus_bonus: float
## Bonus de spécialité maximal, cumul des ré-entraînements compris.
var max_skill_bonus: float
## Volume de données à partir duquel une spécialisation donne la moitié de son effet.
var fine_tune_reference_tokens_t: float
var contamination_bonus: float
var contamination_scandal_chance: float
var contamination_reputation_penalty: float
## Jours de location qu'il faut pouvoir payer pour lancer un entraînement.
var min_days_of_compute_in_bank: int
## Mémoire de grappe nécessaire par milliard de paramètres (fine-tuning, entraînement de zéro).
var fine_tune_gb_per_b: float
var scratch_gb_per_b: float
var model_suffixes: PackedStringArray
var incident_lines: PackedStringArray
var release_lines: PackedStringArray
var scandal_lines: PackedStringArray
var clean_lines: PackedStringArray
var recipes: Array[DataRecipe] = []
var focuses: Array[TrainingFocus] = []
var clusters: Array[TrainingCluster] = []
## Grappe formée par les serveurs achetés du joueur.
var own_cluster: OwnCluster = OwnCluster.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> TrainingSettings:
	var root: Dictionary = JsonLoader.load_object(path, reader)
	var raw: Variant = root.get(ROOT_KEY, {})
	if not raw is Dictionary:
		reader.add_error(path, "« %s » doit être un objet" % ROOT_KEY)
		raw = {}
	return from_dict(raw as Dictionary, path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TrainingSettings:
	var settings: TrainingSettings = TrainingSettings.new()
	settings.max_days = reader.read_int(data, "max_days", context, 1, 3650)
	settings.scratch_params_b = _numbers(data, "scratch_params_b", context, reader)
	settings.scratch_tokens_t = _numbers(data, "scratch_tokens_t", context, reader)
	settings.fine_tune_tokens_t = _numbers(data, "fine_tune_tokens_t", context, reader)
	settings.scratch_context_length = reader.read_int(data, "scratch_context_length", context, 512, 100_000_000)
	settings.scratch_kv_kb_per_sqrt_b = reader.read_float(data, "scratch_kv_kb_per_sqrt_b", context, 0.1, 10_000.0)
	settings.focus_bonus = reader.read_float(data, "focus_bonus", context, 0.0, 1.0)
	settings.fine_tune_reference_tokens_t = reader.read_float(data, "fine_tune_reference_tokens_t", context, 0.0001, 1000.0)
	settings.max_skill_bonus = reader.read_float(data, "max_skill_bonus", context, 0.0, 1.0)
	settings.contamination_bonus = reader.read_float(data, "contamination_bonus", context, 0.0, 1.0)
	settings.contamination_scandal_chance = reader.read_float(data, "contamination_scandal_chance", context, 0.0, 1.0)
	settings.contamination_reputation_penalty = reader.read_float(data, "contamination_reputation_penalty", context, -100.0, 0.0)
	settings.min_days_of_compute_in_bank = reader.read_int(data, "min_days_of_compute_in_bank", context, 0, 365)
	settings.fine_tune_gb_per_b = reader.read_float(data, "fine_tune_gb_per_b", context, 0.1, 1000.0)
	settings.scratch_gb_per_b = reader.read_float(data, "scratch_gb_per_b", context, 0.1, 1000.0)
	settings.model_suffixes = reader.read_string_list(data, "model_suffixes", context)
	settings.incident_lines = reader.read_string_list(data, "incident_lines", context)
	settings.release_lines = reader.read_string_list(data, "release_lines", context)
	settings.scandal_lines = reader.read_string_list(data, "scandal_lines", context)
	settings.clean_lines = reader.read_string_list(data, "clean_lines", context)
	for record: Dictionary in _records(data, "recipes", context, reader):
		settings.recipes.append(DataRecipe.from_dict(record, "%s.recipes" % context, reader))
	for record: Dictionary in _records(data, "focuses", context, reader):
		settings.focuses.append(TrainingFocus.from_dict(record, "%s.focuses" % context, reader))
	for record: Dictionary in _records(data, "clusters", context, reader):
		settings.clusters.append(TrainingCluster.from_dict(record, "%s.clusters" % context, reader))
	var own: Variant = data.get("own_servers")
	if own is Dictionary:
		settings.own_cluster = OwnCluster.from_dict(own as Dictionary, "%s.own_servers" % context, reader)
	elif own != null:
		reader.add_error(context, "« own_servers » doit être un objet")
	if settings.recipes.is_empty() or settings.focuses.is_empty() or settings.clusters.is_empty():
		reader.add_error(context, "il faut au moins une recette, une spécialité et une grappe")
	return settings


func find_recipe(id: StringName) -> DataRecipe:
	for recipe: DataRecipe in recipes:
		if recipe.id == id:
			return recipe
	return null


func find_focus(id: StringName) -> TrainingFocus:
	for focus: TrainingFocus in focuses:
		if focus.id == id:
			return focus
	return null


func find_cluster(id: StringName) -> TrainingCluster:
	for cluster: TrainingCluster in clusters:
		if cluster.id == id:
			return cluster
	return null


static func _numbers(data: Dictionary, key: String, context: String, reader: DataReader) -> Array[float]:
	var result: Array[float] = []
	var raw: Variant = data.get(key)
	if not raw is Array or (raw as Array).is_empty():
		reader.add_error(context, "liste de nombres « %s » manquante ou vide" % key)
		return result
	for value: Variant in raw as Array:
		if not (value is float or value is int) or float(value) <= 0.0:
			reader.add_error(context, "« %s » doit contenir des nombres positifs" % key)
			continue
		result.append(float(value))
	return result


static func _records(data: Dictionary, key: String, context: String, reader: DataReader) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = data.get(key)
	if not raw is Array:
		reader.add_error(context, "liste « %s » manquante" % key)
		return result
	for value: Variant in raw as Array:
		if value is Dictionary:
			result.append(value as Dictionary)
		else:
			reader.add_error(context, "« %s » doit contenir des objets" % key)
	return result
