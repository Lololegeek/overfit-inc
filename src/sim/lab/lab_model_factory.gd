class_name LabModelFactory
extends RefCounted
## Fabrique la fiche (ModelSpec) d'un modèle sorti du labo, à partir du projet
## et, pour un fine-tuning, du modèle de départ. La qualité suit ensuite la
## même loi d'échelle que les autres modèles (voir ModelQuality).

const PUBLISHER: String = "Overfit Inc."
const FAMILY: String = "Overfit"
const LICENSE: String = "Propriétaire (Overfit Inc.)"


static func build(plan: TrainingPlan, base: ModelSpec, model_id: StringName, model_name: String,
		data: GameData, with_contamination: bool) -> ModelSpec:
	var settings: TrainingSettings = data.training
	var recipe: DataRecipe = settings.find_recipe(plan.recipe_id)
	var model: ModelSpec = ModelSpec.new()
	model.id = model_id
	model.name = model_name
	model.publisher = PUBLISHER
	model.family = FAMILY
	model.license = LICENSE
	model.open_weights = false
	if plan.is_fine_tune():
		model.architecture = base.architecture
		model.params_b = base.params_b
		model.active_params_b = base.active_params_b
		model.context_length = base.context_length
		model.kv_kb_per_token = base.kv_kb_per_token
		# Un fine-tuning ne refait pas le pré-entraînement : la perte de base reste
		# celle du modèle de départ, seul le savoir-faire (les bonus) progresse.
		model.training_tokens_t = base.training_tokens_t
		model.data_quality = base.data_quality
		model.skills = base.skills.duplicate()
		model.flavor_text = "Dérivé de %s, ré-entraîné sur %s de tokens (%s)." % [base.name, tokens_text(plan.tokens_t), recipe.name.to_lower()]
	else:
		model.architecture = ModelSpec.Architecture.DENSE
		model.params_b = plan.params_b
		model.active_params_b = plan.params_b
		model.context_length = settings.scratch_context_length
		model.kv_kb_per_token = settings.scratch_kv_kb_per_sqrt_b * sqrt(plan.params_b)
		model.training_tokens_t = plan.tokens_t
		model.data_quality = recipe.quality
		model.flavor_text = "Entraîné de zéro dans le garage : %s B de paramètres, %s de tokens (%s)." % [
			params_text(plan.params_b), tokens_text(plan.tokens_t), recipe.name.to_lower()]
	model.advertised_params_b = model.params_b
	var focus: TrainingFocus = settings.find_focus(plan.focus_id)
	if focus != null:
		var gain: float = focus_gain(plan, settings)
		if focus.is_general():
			for category: StringName in categories(data):
				_add_bonus(model, category, gain * 0.5, settings.max_skill_bonus)
		else:
			_add_bonus(model, focus.category, gain, settings.max_skill_bonus)
	if with_contamination:
		for category: StringName in categories(data):
			_add_bonus(model, category, settings.contamination_bonus, settings.max_skill_bonus + settings.contamination_bonus)
	return model


## Bonus de spécialité d'un projet : plus il y a de données, et des bonnes,
## plus il est fort (la moitié de l'effet à `fine_tune_reference_tokens_t`).
static func focus_gain(plan: TrainingPlan, settings: TrainingSettings) -> float:
	var recipe: DataRecipe = settings.find_recipe(plan.recipe_id)
	var quality: float = recipe.quality if recipe != null else 1.0
	return settings.focus_bonus * quality * plan.tokens_t / (plan.tokens_t + settings.fine_tune_reference_tokens_t)


## Catégories de benchs, sans doublon.
static func categories(data: GameData) -> Array[StringName]:
	var result: Array[StringName] = []
	for bench: BenchDef in data.benches.all():
		if not bench.category in result:
			result.append(bench.category)
	return result


## Ajoute un bonus sans dépasser le plafond (un bonus déjà plus haut est gardé).
static func _add_bonus(model: ModelSpec, category: StringName, bonus: float, cap: float) -> void:
	var current: float = model.skills.get(category, 0.0)
	model.skills[category] = minf(current + bonus, maxf(current, cap))


static func tokens_text(tokens_t: float) -> String:
	if tokens_t < 1.0:
		return "%s milliards" % _number(tokens_t * 1000.0)
	return "%s T" % _number(tokens_t)


static func params_text(params_b: float) -> String:
	return _number(params_b)


static func _number(value: float) -> String:
	return ("%.0f" % value) if is_equal_approx(value, roundf(value)) else ("%.2f" % value).rstrip("0").rstrip(".")
