class_name TrainingPlan
extends RefCounted
## Projet d'entraînement choisi dans le labo : de zéro (taille, tokens) ou à
## partir d'un modèle existant (fine-tuning), avec sa recette de données, sa
## spécialité, sa grappe de calcul et, pour les tricheurs, les questions du test.
## Le calcul suit la règle classique : 6 × paramètres actifs × tokens.

## Un PF-jour : un pétaflop par seconde pendant 24 heures.
const FLOP_PER_PF_DAY: float = 1e15 * 86400.0

## Modèle de départ (vide = entraînement de zéro).
var base_model_id: StringName = &""
## Taille d'un modèle de zéro, en milliards de paramètres.
var params_b: float = 1.0
## Tokens d'entraînement, en milliers de milliards.
var tokens_t: float = 0.05
var recipe_id: StringName = &""
var focus_id: StringName = &""
var cluster_id: StringName = &""
## Entraîner sur les questions des benchs (bonus, avec un risque de scandale).
var contaminate: bool = false


func is_fine_tune() -> bool:
	return base_model_id != &""


## Paramètres qui travaillent à chaque token (les actifs d'un MoE).
func active_params_b(base: ModelSpec) -> float:
	return base.active_params_b if is_fine_tune() and base != null else params_b


## Mémoire de grappe nécessaire : poids, gradients et états de l'optimiseur,
## selon la taille totale du modèle (un MoE garde tous ses experts en mémoire).
func memory_gb(settings: TrainingSettings, base: ModelSpec) -> float:
	if is_fine_tune():
		return (base.params_b if base != null else 0.0) * settings.fine_tune_gb_per_b
	return params_b * settings.scratch_gb_per_b


func compute_pf_days(base: ModelSpec) -> float:
	return 6.0 * active_params_b(base) * 1e9 * tokens_t * 1e12 / FLOP_PER_PF_DAY


## Jours de calcul sur la grappe choisie, sans incident.
func days(settings: TrainingSettings, base: ModelSpec) -> int:
	return days_on(settings.find_cluster(cluster_id), base)


## Jours de calcul sur `cluster` (une grappe louée ou vos serveurs), sans incident.
func days_on(cluster: TrainingCluster, base: ModelSpec) -> int:
	if cluster == null:
		return 0
	return maxi(1, ceili(compute_pf_days(base) / cluster.pf_days_per_day))


func data_cost_cents(settings: TrainingSettings) -> int:
	var recipe: DataRecipe = settings.find_recipe(recipe_id)
	return 0 if recipe == null else roundi(recipe.eur_per_t_tokens * tokens_t * EconomySettings.CENTS_PER_EURO)


func daily_cost_cents(settings: TrainingSettings) -> int:
	var cluster: TrainingCluster = settings.find_cluster(cluster_id)
	return 0 if cluster == null else cluster.cents_per_day()


## Coût prévu sans incident : données + location de la grappe.
func total_cost_cents(settings: TrainingSettings, base: ModelSpec) -> int:
	return total_cost_on(settings, settings.find_cluster(cluster_id), base)


func total_cost_on(settings: TrainingSettings, cluster: TrainingCluster, base: ModelSpec) -> int:
	var daily: int = 0 if cluster == null else cluster.cents_per_day()
	return data_cost_cents(settings) + daily * days_on(cluster, base)


func to_dict() -> Dictionary:
	return {
		"base_model_id": String(base_model_id), "params_b": params_b, "tokens_t": tokens_t,
		"recipe_id": String(recipe_id), "focus_id": String(focus_id), "cluster_id": String(cluster_id),
		"contaminate": contaminate,
	}


static func from_dict(data: Dictionary) -> TrainingPlan:
	var plan: TrainingPlan = TrainingPlan.new()
	plan.base_model_id = SaveRead.id(data, "base_model_id")
	plan.params_b = SaveRead.float_of(data, "params_b", 1.0)
	plan.tokens_t = SaveRead.float_of(data, "tokens_t", 0.05)
	plan.recipe_id = SaveRead.id(data, "recipe_id")
	plan.focus_id = SaveRead.id(data, "focus_id")
	plan.cluster_id = SaveRead.id(data, "cluster_id")
	plan.contaminate = SaveRead.bool_of(data, "contaminate")
	return plan
