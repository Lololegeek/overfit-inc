class_name Lab
extends RefCounted
## Le labo d'entraînement d'Overfit Inc. : un projet à la fois, payé à la
## journée, avec ses incidents, puis la sortie du modèle, son score et, pour
## les tricheurs, le risque de scandale. Il a son propre RNG.

const SEED_SALT: int = 0x1AB0
const MODEL_ID_PREFIX: String = "overfit_"

var rng: RngService
var run: TrainingRun = null
## Modèles sortis du labo, du plus ancien au plus récent.
var models: Array[ModelSpec] = []
var next_number: int = 1


static func create(seed_value: int) -> Lab:
	var lab: Lab = Lab.new()
	lab.rng = RngService.new(seed_value ^ SEED_SALT)
	return lab


func is_busy() -> bool:
	return run != null


func find(model_id: StringName) -> ModelSpec:
	for model: ModelSpec in models:
		if model.id == model_id:
			return model
	return null


## Raison pour laquelle le projet ne peut pas démarrer, ou "".
func check(plan: TrainingPlan, company: Company) -> String:
	var settings: TrainingSettings = company.data.training
	if is_busy():
		return "Le labo entraîne déjà %s." % run.model_name
	if settings.find_recipe(plan.recipe_id) == null or settings.find_focus(plan.focus_id) == null:
		return "Projet incomplet."
	var cluster: TrainingCluster = company.training_cluster(plan.cluster_id)
	if cluster == null:
		if plan.cluster_id == OwnCluster.ID:
			return "Aucun serveur acheté de libre : il en faut un sans contrat ni produit dessus (appli Matos)."
		return "Projet incomplet."
	if cluster.min_tier > company.tier.index:
		return "%s est réservée au palier %s." % [cluster.name, company.data.tiers.at(cluster.min_tier).name]
	var base: ModelSpec = null
	if plan.is_fine_tune():
		base = company.find_model(plan.base_model_id)
		if base == null:
			return "Modèle de départ inconnu."
		if not base.open_weights and find(base.id) == null:
			return "Les poids de %s ne sont pas publics." % base.name
		if not plan.tokens_t in settings.fine_tune_tokens_t:
			return "Volume de données non proposé."
	elif not plan.params_b in settings.scratch_params_b or not plan.tokens_t in settings.scratch_tokens_t:
		return "Taille ou volume de données non proposé."
	var memory: float = plan.memory_gb(settings, base)
	if memory > cluster.memory_gb:
		return "Trop gros pour %s : %s Go de mémoire nécessaires, %s disponibles." % [
			cluster.name, LabModelFactory.params_text(memory), LabModelFactory.params_text(cluster.memory_gb)]
	var days: int = plan.days_on(cluster, base)
	if days > settings.max_days:
		return "%d jours de calcul sur %s : le labo refuse les projets de plus de %d jours." % [days, cluster.name, settings.max_days]
	var needed: int = plan.data_cost_cents(settings) + cluster.cents_per_day() * mini(days, settings.min_days_of_compute_in_bank)
	if company.ledger.balance_cents() < needed:
		return "Trésorerie insuffisante : il faut %s pour les données et les premiers jours de calcul." % Money.format(needed)
	return ""


## Lance un projet : paie les données et réserve le nom du modèle.
func start(plan: TrainingPlan, company: Company, day: int, tick: int) -> String:
	var error: String = check(plan, company)
	if not error.is_empty():
		return error
	var settings: TrainingSettings = company.data.training
	var base: ModelSpec = company.find_model(plan.base_model_id) if plan.is_fine_tune() else null
	var data_cost: int = plan.data_cost_cents(settings)
	if data_cost > 0:
		company.ledger.debit(data_cost, &"training", "Labo : données d'entraînement", tick)
		company.stats.invested_cents += data_cost
	run = TrainingRun.new()
	run.plan = plan
	run.model_id = StringName("%s%d" % [MODEL_ID_PREFIX, next_number])
	run.model_name = "Overfit-%d %s" % [next_number, Provider.pick_line(settings.model_suffixes, rng)]
	run.started_day = day
	run.total_pf_days = plan.compute_pf_days(base)
	next_number += 1
	return ""


## Abandonne le projet en cours (rien n'est remboursé).
func cancel() -> String:
	if not is_busy():
		return "Aucun entraînement en cours."
	run = null
	return ""


## Fin de journée : paie la grappe, avance le calcul, tire un incident et sort
## le modèle s'il est fini. Renvoie le modèle sorti, ou null.
func advance(company: Company, day: int, tick: int, report: DayReport) -> ModelSpec:
	if not is_busy():
		return null
	var settings: TrainingSettings = company.data.training
	var cluster: TrainingCluster = company.training_cluster(run.plan.cluster_id)
	if cluster == null and run.plan.cluster_id == OwnCluster.ID:
		report.lines.append("Labo · En pause : aucun de vos serveurs n'est libre aujourd'hui. Les contrats passent avant la science.")
		return null
	if cluster == null:
		run = null
		return null
	var cost: int = cluster.cents_per_day()
	if cost > 0 and not company.ledger.can_afford(cost):
		report.lines.append("Labo · En pause : la trésorerie ne couvre pas la journée de %s. L'entraînement reprend dès que l'argent revient." % cluster.name)
		return null
	if cost > 0:
		company.ledger.debit(cost, &"training", "Labo : %s" % cluster.name, tick)
		company.stats.invested_cents += cost
		report.add_expense(cost, "Labo, location de calcul : %s" % Money.format_signed(-cost))
	run.progress_pf_days += cluster.pf_days_per_day * company.lab_speed_multiplier()
	if not run.is_done() and rng.chance(cluster.incident_chance_per_day):
		run.progress_pf_days = maxf(0.0, run.progress_pf_days - cluster.pf_days_per_day * rng.next_int_range(1, 2))
		report.lines.append("Labo · %s" % Provider.pick_line(settings.incident_lines, rng))
	if not run.is_done():
		return null
	return _release(company, day, report)


func _release(company: Company, day: int, report: DayReport) -> ModelSpec:
	var settings: TrainingSettings = company.data.training
	var plan: TrainingPlan = run.plan
	var base: ModelSpec = company.find_model(plan.base_model_id) if plan.is_fine_tune() else null
	if plan.is_fine_tune() and base == null:
		run = null
		return null
	var keeps_contamination: bool = false
	var verdict: String = ""
	if plan.contaminate:
		if rng.chance(settings.contamination_scandal_chance):
			var lost: float = company.reputation.change(settings.contamination_reputation_penalty)
			verdict = "%s Réputation : %.1f." % [Provider.pick_line(settings.scandal_lines, rng), lost]
		else:
			keeps_contamination = true
			verdict = Provider.pick_line(settings.clean_lines, rng)
	var model: ModelSpec = LabModelFactory.build(plan, base, run.model_id, run.model_name, company.data, keeps_contamination)
	models.append(model)
	company.stats.trained_models += 1
	var average: float = average_score(model, company.data)
	var line: String = Provider.pick_line(settings.release_lines, rng).replace("{model}", model.name).replace("{score}", "%.1f" % average)
	report.lines.append("Labo · %s" % line)
	company.market.add_news("Jour %d · Overfit Inc. sort %s (moyenne %.1f)." % [day + 1, model.name, average])
	if not verdict.is_empty():
		verdict = verdict.replace("{model}", model.name)
		report.lines.append("Labo · %s" % verdict)
	company.mailbox.add(MailWriter.lab_mail(model, score_lines(model, company), verdict, day))
	run = null
	return model


## Scores en précision complète, tels que les juges les mesurent.
static func scores(model: ModelSpec, data: GameData) -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {}
	var full: Quantization = data.quantizations.find(&"fp16")
	for bench: BenchDef in data.benches.all():
		result[bench.id] = BenchScore.expected(model, full, bench, data.scaling)
	return result


static func average_score(model: ModelSpec, data: GameData) -> float:
	var values: Dictionary[StringName, float] = scores(model, data)
	var total: float = 0.0
	for bench_id: StringName in values:
		total += values[bench_id]
	return total / maxf(1.0, float(values.size()))


## Une ligne par bench : score et place au classement.
static func score_lines(model: ModelSpec, company: Company) -> Array[String]:
	var lines: Array[String] = []
	var values: Dictionary[StringName, float] = scores(model, company.data)
	for bench: BenchDef in company.data.benches.all():
		var entries: Array[LeaderboardEntry] = Leaderboard.for_bench(bench, company.market.rivals, company, company.data)
		var place: int = 1
		for entry: LeaderboardEntry in entries:
			if not entry.is_player and entry.score > values[bench.id]:
				place += 1
		lines.append("%s : %.1f (%de sur %d)" % [bench.name, values[bench.id], place, company.market.rivals.size() + 1])
	return lines
