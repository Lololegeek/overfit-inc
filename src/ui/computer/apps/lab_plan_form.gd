class_name LabPlanForm
extends VBoxContainer
## Formulaire d'un projet d'entraînement : mode (fine-tuning ou de zéro), modèle
## de départ ou taille, volume et recette de données, spécialité, grappe de
## calcul et triche. Garde les choix entre deux reconstructions de la page.

signal plan_changed

const MODE_FINE_TUNE: int = 0
const MODE_SCRATCH: int = 1
const DEFAULT_BASE: StringName = &"qwan_2_5_7b"

var mode: int = MODE_FINE_TUNE
var base_id: StringName = &""
var params_b: float = 7.0
var fine_tune_tokens_t: float = 0.05
var scratch_tokens_t: float = 0.2
var recipe_id: StringName = &"web_filtered"
var focus_id: StringName = &"general"
var cluster_id: StringName = &"alibubba_used"
var contaminate: bool = false
var _company: Company


func build(company: Company) -> void:
	_company = company
	OsStyle.clear(self)
	add_theme_constant_override("separation", 6)
	var settings: TrainingSettings = company.data.training
	if base_id == &"" or not _bases().has(base_id):
		base_id = DEFAULT_BASE if _bases().has(DEFAULT_BASE) else _bases()[0]
	_add_picker("ModePicker", "Projet", ["Fine-tuner un modèle existant", "Entraîner de zéro"] as Array[String], mode,
			func(index: int) -> void: mode = index)
	if mode == MODE_FINE_TUNE:
		var bases: Array[StringName] = _bases()
		var names: Array[String] = []
		for model_id: StringName in bases:
			var model: ModelSpec = company.find_model(model_id)
			names.append("%s · %s B" % [model.name, LabModelFactory.params_text(model.params_b)])
		_add_picker("BasePicker", "Départ", names, bases.find(base_id),
				func(index: int) -> void: base_id = bases[index])
		_add_number_picker("TokensPicker", "Données", settings.fine_tune_tokens_t, fine_tune_tokens_t, true,
				func(value: float) -> void: fine_tune_tokens_t = value)
	else:
		_add_number_picker("SizePicker", "Taille", settings.scratch_params_b, params_b, false,
				func(value: float) -> void: params_b = value)
		_add_number_picker("TokensPicker", "Données", settings.scratch_tokens_t, scratch_tokens_t, true,
				func(value: float) -> void: scratch_tokens_t = value)
	var recipe_names: Array[String] = []
	var recipe_ids: Array[StringName] = []
	for recipe: DataRecipe in settings.recipes:
		recipe_ids.append(recipe.id)
		recipe_names.append("%s · qualité ×%.1f · %s / T tokens" % [recipe.name, recipe.quality,
				Money.format(roundi(recipe.eur_per_t_tokens * EconomySettings.CENTS_PER_EURO))])
	_add_picker("RecipePicker", "Recette", recipe_names, recipe_ids.find(recipe_id),
			func(index: int) -> void: recipe_id = recipe_ids[index])
	var focus_names: Array[String] = []
	var focus_ids: Array[StringName] = []
	for focus: TrainingFocus in settings.focuses:
		focus_ids.append(focus.id)
		focus_names.append(focus.name)
	_add_picker("FocusPicker", "Spécialité", focus_names, focus_ids.find(focus_id),
			func(index: int) -> void: focus_id = focus_ids[index])
	var cluster_names: Array[String] = []
	var cluster_ids: Array[StringName] = []
	if not company.bought_servers().is_empty():
		cluster_ids.append(OwnCluster.ID)
		cluster_names.append(_own_cluster_label(company))
	for cluster: TrainingCluster in settings.clusters:
		cluster_ids.append(cluster.id)
		var lock: String = "" if cluster.min_tier <= company.tier.index else " · palier %s" % company.data.tiers.at(cluster.min_tier).name
		cluster_names.append("%s · %s Go · %s / jour%s" % [cluster.name, LabModelFactory.params_text(cluster.memory_gb),
				Money.format(cluster.cents_per_day()), lock])
	_add_picker("ClusterPicker", "Calcul", cluster_names, cluster_ids.find(cluster_id),
			func(index: int) -> void: cluster_id = cluster_ids[index])
	var cheat: CheckBox = CheckBox.new()
	cheat.name = "CheatBox"
	cheat.focus_mode = Control.FOCUS_NONE
	cheat.text = "Réviser avec les questions des benchs (triche : gros bonus, risque de scandale)"
	cheat.add_theme_font_size_override("font_size", OsStyle.SIZE_SMALL)
	cheat.button_pressed = contaminate
	cheat.toggled.connect(func(pressed: bool) -> void:
		contaminate = pressed
		plan_changed.emit())
	add_child(cheat)


func plan() -> TrainingPlan:
	var result: TrainingPlan = TrainingPlan.new()
	if mode == MODE_FINE_TUNE:
		result.base_model_id = base_id
		result.tokens_t = fine_tune_tokens_t
	else:
		result.params_b = params_b
		result.tokens_t = scratch_tokens_t
	result.recipe_id = recipe_id
	result.focus_id = focus_id
	result.cluster_id = cluster_id
	result.contaminate = contaminate
	return result


## Vos serveurs achetés : combien sont libres, leur mémoire, et pas de loyer.
static func _own_cluster_label(company: Company) -> String:
	var cluster: TrainingCluster = company.training_cluster(OwnCluster.ID)
	var total: int = company.bought_servers().size()
	if cluster == null:
		return "%s · aucun libre sur %d" % [company.data.training.own_cluster.name, total]
	return "%s · %d libre%s sur %d · %s Go · sans loyer" % [company.data.training.own_cluster.name,
			OwnCluster.free_servers(company).size(), "s" if OwnCluster.free_servers(company).size() > 1 else "",
			total, LabModelFactory.params_text(cluster.memory_gb)]


## Modèles dont on peut repartir : poids publics ou modèles maison.
func _bases() -> Array[StringName]:
	var result: Array[StringName] = []
	for model: ModelSpec in _company.all_models():
		if model.open_weights or _company.lab.find(model.id) != null:
			result.append(model.id)
	return result


func _add_picker(node_name: String, caption: String, items: Array[String], selected: int, on_pick: Callable) -> void:
	var line: HBoxContainer = OsStyle.row()
	var title: Label = OsStyle.label(caption, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED)
	title.custom_minimum_size.x = 90
	line.add_child(title)
	var picker: OptionButton = OsStyle.option_button()
	picker.name = node_name
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for item: String in items:
		picker.add_item(item)
	picker.select(maxi(0, selected))
	picker.item_selected.connect(func(index: int) -> void:
		on_pick.call(index)
		plan_changed.emit())
	line.add_child(picker)
	add_child(line)


func _add_number_picker(node_name: String, caption: String, values: Array[float], current: float,
		is_tokens: bool, on_pick: Callable) -> void:
	var labels: Array[String] = []
	var selected: int = 0
	for i: int in values.size():
		labels.append(("%s de tokens" % LabModelFactory.tokens_text(values[i])) if is_tokens
				else ("%s milliards de paramètres" % LabModelFactory.params_text(values[i])))
		if is_equal_approx(values[i], current):
			selected = i
	if not values.is_empty():
		on_pick.call(values[selected])
	_add_picker(node_name, caption, labels, selected, func(index: int) -> void: on_pick.call(values[index]))
