extends RefCounted
## Joueur automatique, simple et un peu prudent, pour vérifier que la partie
## se joue du début à la fin : signer ce qui passe, louer quand la trésorerie
## le permet, entraîner des modèles maison. Il ne triche jamais.

const QUANT: StringName = &"q4"
## Charge type pour choisir un modèle qui tient en mémoire.
const SIZING_WORKLOAD: Array[int] = [6, 1200, 400]
const MAX_RENTALS: int = 10
const MAX_STAFF: int = 3
const BUILD_GPU: StringName = &"rtx_4090"

var _focus_turn: int = 0


func play_day(company: Company, day: int, tick: int) -> void:
	_rent(company, day, tick)
	for deployment: Deployment in company.deployments():
		_deploy_best(company, deployment)
	var machines: Array[Deployment] = company.deployments()
	machines.sort_custom(func(a: Deployment, b: Deployment) -> bool: return _reliability(company, a) > _reliability(company, b))
	var reliable: int = machines.filter(func(d: Deployment) -> bool: return d.is_rented() and _reliability(company, d) >= 0.5).size()
	for contract: Contract in company.offers():
		for deployment: Deployment in machines:
			if reliable >= 2 and _reliability(company, deployment) < 0.5:
				continue
			if deployment.is_serving() and not deployment.is_down() and company.predict(contract, deployment.id).ok \
					and company.would_break(contract, deployment.id).is_empty():
				company.accept(contract.id, deployment.id)
				break
	_train(company, day, tick)
	_hire(company, day)
	_build(company, day, tick)
	_raise(company, day, tick)


## Embauche jusqu'à trois personnes quand la trésorerie couvre deux mois de salaires.
func _hire(company: Company, day: int) -> void:
	if company.staff.size() >= MAX_STAFF:
		return
	for candidate: Employee in company.staff.candidates:
		var role: StaffRole = company.data.staff.find_role(candidate.role_id)
		if role.min_tier <= company.tier.index \
				and company.ledger.balance_cents() > (company.staff.payroll_cents() + candidate.salary_cents) * 60:
			company.hire(candidate.id, day)
			return


## Monte un serveur à soi dans le garage dès que c'est largement abordable.
func _build(company: Company, day: int, tick: int) -> void:
	if company.tier.index < 1 or not company.bought_servers().is_empty():
		return
	var gpu: GpuSpec = company.data.gpus.find(BUILD_GPU)
	if gpu != null and company.ledger.balance_cents() > company.server_price_cents(gpu, 1, day) * 4:
		company.build_server(company.data.infra.home_site().id, gpu.id, 1, day, tick)


## Pitche sérieusement devant le premier investisseur venu dès que possible.
func _raise(company: Company, day: int, tick: int) -> void:
	if not company.funding.blocker(company, day).is_empty():
		return
	var round_def: FundingRound = company.funding.next_round(company.data.funding)
	var investors: Array[Investor] = company.data.funding.investors_for(round_def.id)
	if not investors.is_empty():
		company.pitch(investors[0].id, &"serious", day, tick)


func _reliability(company: Company, deployment: Deployment) -> float:
	if not deployment.is_rented():
		return 0.5
	return _provider_reliability(company.data.providers.find(deployment.rental.provider_id))


func _provider_reliability(provider: Provider) -> float:
	return maxf(0.0, 1.0 - 5.0 * provider.outage_chance_per_day)


func _rent(company: Company, day: int, tick: int) -> void:
	if company.rentals().size() >= MAX_RENTALS:
		# Rendre une machine peu fiable dès qu'elle ne sert plus, pour la remplacer.
		for deployment: Deployment in company.rentals():
			if _reliability(company, deployment) < 0.5 and company.concurrent_on(deployment.id) == 0:
				company.release_server(deployment.id)
				break
		if company.rentals().size() >= MAX_RENTALS:
			return
	var best: ServerOffer = null
	var best_value: float = 0.0
	for provider: Provider in company.data.providers.all():
		# Un joueur prudent se méfie des hébergeurs qui tombent en panne tous les quatre matins.
		var reliability: float = _provider_reliability(provider)
		if reliability < 0.5 and company.rentals().size() >= 2:
			continue
		for offer: ServerOffer in provider.offers:
			if offer.min_tier > company.tier.index:
				continue
			var reserve: int = offer.setup_fee_cents + company.rent_price_cents(offer, day) * 20
			if company.ledger.balance_cents() < reserve * 2:
				continue
			var value: float = offer.gpu.vram_gb * offer.gpu_count * reliability
			if best == null or value > best_value:
				best = offer
				best_value = value
	if best != null:
		company.rent_server(best.id, day, tick)


## Charge le meilleur modèle (moyenne des benchs) qui tient sur la machine,
## sauf si des contrats y tournent déjà.
func _deploy_best(company: Company, deployment: Deployment) -> void:
	if deployment.is_serving() and company.concurrent_on(deployment.id) > 0:
		return
	var quant: Quantization = company.data.quantizations.find(QUANT)
	var workload: Workload = Workload.new(SIZING_WORKLOAD[0], SIZING_WORKLOAD[1], SIZING_WORKLOAD[2])
	var memory: float = deployment.gpu.vram_gb * deployment.gpu_count
	var best: ModelSpec = null
	var best_score: float = -1.0
	for model: ModelSpec in company.all_models():
		if InferencePerf.vram_required_gb(model, quant, workload, company.data.perf) > memory:
			continue
		var score: float = Lab.average_score(model, company.data)
		if score > best_score:
			best = model
			best_score = score
	if best != null and best.id != deployment.model_id:
		company.deploy(deployment.id, best.id, QUANT)


## Lance le projet qui promet la meilleure moyenne (fine-tuning ou entraînement
## de zéro), parmi ceux qu'on peut payer trois fois et finir en 60 jours.
func _train(company: Company, day: int, tick: int) -> void:
	if company.lab.is_busy():
		return
	var settings: TrainingSettings = company.data.training
	var focus: StringName = settings.focuses[_focus_turn % settings.focuses.size()].id
	var candidates: Array[TrainingPlan] = []
	for model: ModelSpec in company.all_models():
		if model.open_weights or company.lab.find(model.id) != null:
			for tokens: float in settings.fine_tune_tokens_t:
				candidates.append(_plan(model.id, 0.0, tokens, &"curated", focus))
	for params: float in settings.scratch_params_b:
		for tokens: float in settings.scratch_tokens_t:
			for recipe: DataRecipe in settings.recipes:
				candidates.append(_plan(&"", params, tokens, recipe.id, focus))
	var best: TrainingPlan = null
	var best_score: float = 0.0
	for model: ModelSpec in company.lab.models:
		best_score = maxf(best_score, Lab.average_score(model, company.data))
	for candidate: TrainingPlan in candidates:
		var base: ModelSpec = company.find_model(candidate.base_model_id) if candidate.is_fine_tune() else null
		for cluster: TrainingCluster in settings.clusters:
			candidate.cluster_id = cluster.id
			if not company.lab.check(candidate, company).is_empty() or candidate.days(settings, base) > 60:
				continue
			if company.ledger.balance_cents() < candidate.total_cost_cents(settings, base) * 3:
				continue
			var model: ModelSpec = LabModelFactory.build(candidate, base, &"bot", "Bot", company.data, false)
			var score: float = Lab.average_score(model, company.data)
			if score > best_score:
				best = TrainingPlan.from_dict(candidate.to_dict())
				best_score = score
	if best != null and company.lab.start(best, company, day, tick).is_empty():
		_focus_turn += 1


func _plan(base_id: StringName, params: float, tokens: float, recipe: StringName, focus: StringName) -> TrainingPlan:
	var plan: TrainingPlan = TrainingPlan.new()
	plan.base_model_id = base_id
	plan.params_b = params
	plan.tokens_t = tokens
	plan.recipe_id = recipe
	plan.focus_id = focus
	return plan
