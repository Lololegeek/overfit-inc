class_name Company
extends RefCounted
## État de l'entreprise du joueur et ses actions : trésorerie, réputation,
## déploiements, offres et contrats. Chaque fin de journée règle les contrats
## en cours, paie les charges, fait expirer les offres et en génère de nouvelles.
##
## Pur RefCounted : aucune dépendance à la scène, entièrement testable.

const HOME_DEPLOYMENT: StringName = &"home_pc"
const HOME_DEPLOYMENT_NAME: String = "PC du garage"
## Contrats terminés conservés pour l'historique affiché.
const MAX_FINISHED_KEPT: int = 30

var data: GameData
var settings: EconomySettings
var ledger: Ledger
var reputation: Reputation
var rng: RngService
var _contracts: Array[Contract] = []
var _deployments: Array[Deployment] = []
var _next_contract_id: int = 1


static func create(game_data: GameData, seed_value: int) -> Company:
	var company: Company = Company.new()
	company.data = game_data
	company.settings = game_data.economy
	company.ledger = Ledger.new(company.settings.starting_cash_cents)
	company.reputation = Reputation.new(company.settings.starting_reputation)
	company.rng = RngService.new(seed_value)
	var gpu: GpuSpec = game_data.gpus.find(company.settings.starting_gpu)
	company._deployments.append(Deployment.new(HOME_DEPLOYMENT, HOME_DEPLOYMENT_NAME, gpu, company.settings.starting_gpu_count))
	return company


# --- Lecture ------------------------------------------------------------------

func deployments() -> Array[Deployment]:
	return _deployments.duplicate()


func find_deployment(deployment_id: StringName) -> Deployment:
	for deployment: Deployment in _deployments:
		if deployment.id == deployment_id:
			return deployment
	return null


func find_contract(contract_id: int) -> Contract:
	for contract: Contract in _contracts:
		if contract.id == contract_id:
			return contract
	return null


func offers() -> Array[Contract]:
	return _where(func(c: Contract) -> bool: return c.is_offer())


func active_contracts() -> Array[Contract]:
	return _where(func(c: Contract) -> bool: return c.is_active())


func finished_contracts() -> Array[Contract]:
	return _where(func(c: Contract) -> bool: return c.is_finished())


func _where(predicate: Callable) -> Array[Contract]:
	var result: Array[Contract] = []
	for contract: Contract in _contracts:
		if predicate.call(contract):
			result.append(contract)
	return result


## Requêtes simultanées servies par un déploiement (contrats actifs).
func concurrent_on(deployment_id: StringName) -> int:
	var total: int = 0
	for contract: Contract in active_contracts():
		if contract.deployment_id == deployment_id:
			total += contract.workload.concurrent_requests
	return total


## Revenu journalier si tous les contrats actifs tiennent leur SLA.
func daily_revenue_cents() -> int:
	var total: int = 0
	for contract: Contract in active_contracts():
		total += contract.daily_pay_cents
	return total


## Charges fixes d'une journée : loyer et électricité de tous les déploiements.
func daily_costs_cents() -> int:
	var total: int = settings.rent_per_day_cents
	for deployment: Deployment in _deployments:
		total += deployment.electricity_cents_per_day(settings.electricity_eur_per_kwh)
	return total


## SLA prévu pour un contrat s'il était (ou est) servi par ce déploiement.
func predict(contract: Contract, deployment_id: StringName) -> SlaResult:
	var deployment: Deployment = find_deployment(deployment_id)
	var load: int = concurrent_on(deployment_id)
	if not (contract.is_active() and contract.deployment_id == deployment_id):
		load += contract.workload.concurrent_requests
	return SlaCheck.evaluate(contract, deployment, load, data)


# --- Actions du joueur --------------------------------------------------------

## Charge un modèle sur un déploiement. Renvoie une erreur lisible, ou "".
func deploy(deployment_id: StringName, model_id: StringName, quant_id: StringName) -> String:
	var deployment: Deployment = find_deployment(deployment_id)
	if deployment == null:
		return "Machine inconnue."
	if data.models.find(model_id) == null:
		return "Modèle inconnu."
	if data.quantizations.find(quant_id) == null:
		return "Quantification inconnue."
	deployment.model_id = model_id
	deployment.quant_id = quant_id
	return ""


func accept(contract_id: int, deployment_id: StringName) -> String:
	var contract: Contract = find_contract(contract_id)
	if contract == null or not contract.is_offer():
		return "Cette offre n'est plus disponible."
	if find_deployment(deployment_id) == null:
		return "Machine inconnue."
	contract.status = Contract.Status.ACTIVE
	contract.deployment_id = deployment_id
	return ""


## Résilie un contrat actif : pénalité de quelques jours de paiement et perte de réputation.
func cancel(contract_id: int, tick: int) -> String:
	var contract: Contract = find_contract(contract_id)
	if contract == null or not contract.is_active():
		return "Ce contrat n'est pas en cours."
	contract.status = Contract.Status.CANCELLED
	var penalty: int = contract.daily_pay_cents * settings.cancellation_penalty_days
	if penalty > 0:
		ledger.debit(penalty, &"penalty", "Résiliation : %s" % contract.client_name, tick)
	reputation.change(settings.reputation_contract_cancelled)
	_prune_finished()
	return ""


# --- Temps --------------------------------------------------------------------

## Offres du premier jour de partie.
func open_first_day(day: int) -> int:
	return _generate_offers(day)


## Clôt la journée `day` : règle les contrats, paie les charges, renouvelle les offres.
func end_day(day: int, tick: int) -> DayReport:
	var report: DayReport = DayReport.new()
	report.day = day
	var reputation_before: float = reputation.value()
	for contract: Contract in active_contracts():
		_settle(contract, tick, report)
	_pay_fixed_costs(tick, report)
	for contract: Contract in offers():
		if contract.offer_expires_day <= day:
			contract.status = Contract.Status.EXPIRED
	_prune_finished()
	report.new_offers = _generate_offers(day + 1)
	report.reputation_delta = reputation.value() - reputation_before
	return report


func _settle(contract: Contract, tick: int, report: DayReport) -> void:
	var result: SlaResult = predict(contract, contract.deployment_id)
	contract.last_result = result
	contract.days_served += 1
	if result.ok:
		report.contracts_met += 1
		ledger.credit(contract.daily_pay_cents, &"contract", "Contrat : %s" % contract.client_name, tick)
		report.add_income(contract.daily_pay_cents, "%s : SLA tenu, %s" % [contract.client_name, Money.format_signed(contract.daily_pay_cents)])
		reputation.change(settings.reputation_per_good_day)
	else:
		report.contracts_failed += 1
		contract.days_failed += 1
		if contract.penalty_cents > 0:
			ledger.debit(contract.penalty_cents, &"penalty", "Pénalité SLA : %s" % contract.client_name, tick)
		report.add_expense(contract.penalty_cents, "%s : SLA raté (%s), %s" % [contract.client_name, result.summary(), Money.format_signed(-contract.penalty_cents)])
		reputation.change(settings.reputation_per_bad_day)
	if contract.days_remaining() <= 0:
		contract.status = Contract.Status.COMPLETED
		reputation.change(settings.reputation_contract_completed)
		report.lines.append("%s : contrat terminé." % contract.client_name)


func _pay_fixed_costs(tick: int, report: DayReport) -> void:
	if settings.rent_per_day_cents > 0:
		ledger.debit(settings.rent_per_day_cents, &"rent", "Loyer du garage", tick)
		report.add_expense(settings.rent_per_day_cents, "Loyer du garage : %s" % Money.format_signed(-settings.rent_per_day_cents))
	for deployment: Deployment in _deployments:
		var cost: int = deployment.electricity_cents_per_day(settings.electricity_eur_per_kwh)
		if cost > 0:
			ledger.debit(cost, &"power", "Électricité : %s" % deployment.name, tick)
			report.add_expense(cost, "Électricité %s : %s" % [deployment.name, Money.format_signed(-cost)])


func _generate_offers(day: int) -> int:
	var expected: float = settings.offers_per_day(reputation.value())
	var count: int = int(expected) + (1 if rng.chance(expected - int(expected)) else 0)
	var room: int = settings.max_open_offers - offers().size()
	count = mini(count, room)
	var available: Array[ClientProfile] = data.clients.available_at(reputation.value())
	var created: int = 0
	for i: int in count:
		var client: ClientProfile = ContractGenerator.pick_client(available, rng)
		if client == null:
			break
		_contracts.append(ContractGenerator.generate(client, _next_contract_id, day, rng))
		_next_contract_id += 1
		created += 1
	return created


func _prune_finished() -> void:
	var finished: Array[Contract] = finished_contracts()
	var excess: int = finished.size() - MAX_FINISHED_KEPT
	for i: int in excess:
		_contracts.erase(finished[i])
