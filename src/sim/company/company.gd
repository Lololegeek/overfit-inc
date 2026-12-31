class_name Company
extends RefCounted
## État de l'entreprise du joueur et ses actions : trésorerie, réputation,
## déploiements (PC du garage et serveurs loués), prêts, offres et contrats.
## Chaque fin de journée tire les pannes, règle les contrats en cours, paie les
## charges et les prêts, vérifie la faillite, fait expirer les offres et en
## génère de nouvelles.
##
## Pur RefCounted : aucune dépendance à la scène, entièrement testable.

const HOME_DEPLOYMENT: StringName = &"home_pc"
const HOME_DEPLOYMENT_NAME: String = "PC du garage"
## Contrats terminés conservés pour l'historique affiché.
const MAX_FINISHED_KEPT: int = 30
const MAIL_SEED_SALT: int = 0x3A11
## Une Gazette de l'IA arrive tous les 7 jours.
const GAZETTE_EVERY_DAYS: int = 7
## Mode Sandbox : la trésorerie est remise à un milliard d'euros chaque soir.
const SANDBOX_CASH_CENTS: int = 1_000_000_000 * 100

var data: GameData
var settings: EconomySettings
var ledger: Ledger
var reputation: Reputation
var rng: RngService
var loans: LoanBook = LoanBook.new()
var bankruptcy: Bankruptcy
var market: Market
var events: EventDirector
var tier: CompanyTier = CompanyTier.new()
var mailbox: Mailbox = Mailbox.new()
var mail_rng: RngService
var stats: CompanyStats = CompanyStats.new()
var goals: GoalTracker = GoalTracker.new()
var lab: Lab
var infra: Infrastructure
var staff: Staff
var saga: Saga = Saga.new()
## Offres de rachat par les géants de l'IA (une fin de partie alternative).
var acquisitions: Acquisitions
## Défi de la semaine (petit objectif de 7 jours avec prime).
var challenges: WeeklyChallenges
var street: StreetMarket
var funding: Funding
## API au token et chatbot à abonnements.
var products: Products
## Atelier de robots : gammes conçues par le joueur et leurs flottes.
var robots: Robots
## Établi du garage : machines et prototypes à monter soi-même.
var workshop: Workshop
## Agents IA lancés depuis AgentOps.
var agents: AgentTeam
## Assistants IA et gadgets IA vendus au grand public (Persona, Bidule).
var store: ConsumerStore
## Mégaprojets de fin de partie (effets permanents).
var megaprojects: Megaprojects = Megaprojects.new()
## Le Gratte-Cloud : le siège, construit étage par étage.
var tower: Tower = Tower.new()
## Prologue guidé d'une nouvelle partie (fini d'office en Sandbox).
var prologue: Prologue = Prologue.new()
## Trophées débloqués (succès drôles, hors campagne).
var achievements: AchievementTracker = AchievementTracker.new()
## Fil du réseau social Pioupiou.
var feed: Feed
## Mode Sandbox : argent illimité, ni faillite ni campagne.
var sandbox: bool = false
var _contracts: Array[Contract] = []
var _deployments: Array[Deployment] = []
var _next_contract_id: int = 1
var _next_rental_number: int = 1
## Réputation que les SLA ratés peuvent encore coûter, et les SLA tenus rapporter, aujourd'hui.
var _sla_loss_left: float = 0.0
var _sla_gain_left: float = 0.0


static func create(game_data: GameData, seed_value: int) -> Company:
	var company: Company = Company.new()
	company.data = game_data
	company.settings = game_data.economy
	company.ledger = Ledger.new(company.settings.starting_cash_cents)
	company.reputation = Reputation.new(company.settings.starting_reputation)
	company.rng = RngService.new(seed_value)
	company.bankruptcy = Bankruptcy.new(company.settings.bankruptcy_grace_days)
	company.market = Market.create(game_data, seed_value)
	company.events = EventDirector.create(seed_value)
	company.mail_rng = RngService.new(seed_value ^ MAIL_SEED_SALT)
	company.lab = Lab.create(seed_value)
	company.infra = Infrastructure.create(game_data.infra, seed_value)
	company.staff = Staff.create(seed_value)
	if game_data.staff.morale != null:
		company.staff.morale = TeamMorale.create(game_data.staff.morale)
	company.funding = Funding.create(game_data.funding, seed_value)
	company.street = StreetMarket.create(seed_value)
	company.products = Products.create(game_data.products, seed_value)
	company.robots = Robots.create(seed_value)
	company.tower = Tower.create(seed_value)
	company.workshop = Workshop.create(game_data.workshop, seed_value)
	company.agents = AgentTeam.create(seed_value)
	company.store = ConsumerStore.create(seed_value)
	company.feed = Feed.create(seed_value)
	company.acquisitions = Acquisitions.create(seed_value)
	company.challenges = WeeklyChallenges.create(seed_value)
	company.feed.welcome(game_data.feed, company)
	company.mailbox.add(MailWriter.welcome_mail())
	var gpu: GpuSpec = game_data.gpus.find(company.settings.starting_gpu)
	var home: Deployment = Deployment.new(HOME_DEPLOYMENT, HOME_DEPLOYMENT_NAME, gpu, company.settings.starting_gpu_count)
	home.site_id = game_data.infra.home_site().id
	company._deployments.append(home)
	return company


## Argent qui compte pour les paliers : la trésorerie, sans l'argent levé ni
## les prêts encore dus, plus ce qui a été investi (labo, lieux, matériel,
## Gratte-Cloud ; les robots et leurs agences pour ce qu'ils valent à la revente).
## On grandit avec ce qu'on gagne ; dépenser l'argent des VC dans des GPU ne
## fait pas reculer, l'empocher ne fait pas avancer.
func tier_progress_cents() -> int:
	return ledger.balance_cents() - funding.raised_total_cents - loans.outstanding_cents() + stats.invested_cents


## Passe la partie en mode Sandbox : un milliard d'euros, tous les paliers,
## plus de faillite ni d'objectifs. On joue pour le plaisir de tout casser.
func enable_sandbox(tick: int) -> void:
	sandbox = true
	prologue.finished = true
	_top_up_sandbox(tick)
	tier.check(ledger.balance_cents(), data.tiers, DayReport.new())


func _top_up_sandbox(tick: int) -> void:
	var missing: int = SANDBOX_CASH_CENTS - ledger.balance_cents()
	if missing > 0:
		ledger.credit(missing, &"sandbox", "Mode Sandbox : la planche à billets tourne", tick)


# --- Lecture ------------------------------------------------------------------

func deployments() -> Array[Deployment]:
	return _deployments.duplicate()


## Serveurs loués, du plus ancien au plus récent.
func rentals() -> Array[Deployment]:
	var result: Array[Deployment] = []
	for deployment: Deployment in _deployments:
		if deployment.is_rented():
			result.append(deployment)
	return result


func is_bankrupt() -> bool:
	return bankruptcy.is_bankrupt()


## Modèle du catalogue ou sorti du labo, ou null.
func find_model(model_id: StringName) -> ModelSpec:
	var model: ModelSpec = data.models.find(model_id)
	return model if model != null else lab.find(model_id)


## Modèles du catalogue puis ceux du labo.
func all_models() -> Array[ModelSpec]:
	var result: Array[ModelSpec] = data.models.all()
	result.append_array(lab.models)
	return result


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


## Requêtes simultanées servies par un déploiement (contrats actifs, API et chatbot).
func concurrent_on(deployment_id: StringName) -> int:
	var total: int = products.load_slots_on(deployment_id) + side_load_slots(deployment_id)
	for contract: Contract in active_contracts():
		if contract.deployment_id == deployment_id:
			total += contract.workload.concurrent_requests
	return total


## Charge des agents IA et des assistants grand public sur une machine.
func side_load_slots(deployment_id: StringName) -> int:
	return agents.load_slots_on(data.agents, deployment_id) + store.load_slots_on(deployment_id)


func side_kv_tokens(deployment_id: StringName) -> int:
	return agents.kv_tokens_on(data.agents, deployment_id) + store.kv_tokens_on(data.consumer, deployment_id)


## Revenu journalier si tous les contrats actifs tiennent leur SLA, plus l'API
## (dernière journée) et les abonnements en cours.
func daily_revenue_cents() -> int:
	var total: int = products.daily_revenue_cents() + robots.daily_revenue_cents() + tower.daily_income_cents(data.tower) + store.daily_revenue_cents()
	for contract: Contract in active_contracts():
		total += contract.daily_pay_cents
	return total


## Chiffre d'affaires quotidien vu par les investisseurs : sans les recettes du
## Gratte-Cloud, et avec des robots plafonnés (ils n'y croient qu'à moitié).
func investor_revenue_cents() -> int:
	var workshop_part: int = robots.daily_revenue_cents()
	return daily_revenue_cents() - tower.daily_income_cents(data.tower) - workshop_part \
			+ mini(workshop_part, data.funding.robot_revenue_cap_cents)


## Charges prévues d'une journée : loyer du garage, électricité, serveurs loués,
## entretien des lieux achetés et remboursements de prêts (hors pannes et frais surprise).
func daily_costs_cents() -> int:
	var total: int = settings.rent_per_day_cents + loans.daily_payments_cents()
	for deployment: Deployment in _deployments:
		total += roundi(deployment.electricity_cents_per_day(settings.electricity_eur_per_kwh) * site_pue(deployment))
		if deployment.is_rented():
			total += deployment.rental.price_per_day_cents
	for site_id: StringName in infra.sites:
		total += data.infra.find_site(site_id).upkeep_cents_per_day
	return total + staff.payroll_cents() + robots.agencies.rent_cents(data.robots) + tower.daily_charges_cents(data.tower)


# --- Matériel possédé ---------------------------------------------------------

## Machines du joueur (PC du garage et serveurs achetés), sans les locations.
func owned_servers() -> Array[Deployment]:
	var result: Array[Deployment] = []
	for deployment: Deployment in _deployments:
		if not deployment.is_rented():
			result.append(deployment)
	return result


## Serveurs achetés (hors PC de départ).
func bought_servers() -> Array[Deployment]:
	var result: Array[Deployment] = []
	for deployment: Deployment in _deployments:
		if deployment.is_bought():
			result.append(deployment)
	return result


func site_used(site_id: StringName) -> int:
	var count: int = 0
	for deployment: Deployment in _deployments:
		if deployment.site_id == site_id and not deployment.is_rented():
			count += 1
	return count + workshop.reserved_on(site_id)


## PUE du lieu d'une machine (1 pour une location : l'électricité est dans le loyer).
func site_pue(deployment: Deployment) -> float:
	var site: SiteDef = data.infra.find_site(deployment.site_id)
	return site.pue if site != null else 1.0


## Prix d'un serveur neuf ce jour-là (une pénurie de GPU fait aussi monter le matériel).
func server_price_cents(gpu: GpuSpec, count: int, day: int) -> int:
	return ServerShop.build_price_cents(data.infra, gpu, count, events.multiplier(&"rent_multiplier", day))


func buy_site(site_id: StringName, tick: int) -> String:
	var site: SiteDef = data.infra.find_site(site_id)
	if site == null:
		return "Ce lieu n'existe pas."
	if infra.owns(site_id):
		return "Vous possédez déjà %s." % site.name
	if is_bankrupt():
		return "Une entreprise en faillite n'achète pas de bunker."
	if site.min_tier > tier.index:
		return "Lieu réservé au palier « %s »." % data.tiers.at(site.min_tier).name
	if not ledger.can_afford(site.price_cents):
		return "Pas assez d'argent : il faut %s." % Money.format(site.price_cents)
	ledger.debit(site.price_cents, &"infra", "Achat : %s" % site.name, tick)
	stats.invested_cents += site.price_cents
	infra.sites.append(site_id)
	return ""


## Pourquoi ce serveur ne peut pas aller dans ce lieu (vide si tout va bien).
func server_refusal(site_id: StringName, gpu_id: StringName, count: int) -> String:
	var site: SiteDef = data.infra.find_site(site_id)
	if site == null or not infra.owns(site_id):
		return "Il faut d'abord posséder ce lieu."
	var gpu: GpuSpec = data.gpus.find(gpu_id)
	if gpu == null:
		return "GPU inconnu."
	if count < 1 or count > data.infra.max_gpus_per_server:
		return "Un serveur accueille de 1 à %d GPU." % data.infra.max_gpus_per_server
	if is_bankrupt():
		return "Une entreprise en faillite ne monte plus de serveurs."
	var needed_tier: int = data.infra.gpu_min_tier(gpu)
	if needed_tier > tier.index:
		return "%s est réservé au palier « %s »." % [gpu.name, data.tiers.at(needed_tier).name]
	if site_used(site_id) >= site.slots:
		return "%s est plein (%d serveur%s)." % [site.name, site.slots, "s" if site.slots > 1 else ""]
	return ""


## Achète un serveur de `count` GPU déjà monté dans un lieu possédé. Le joueur,
## lui, passe par l'atelier (`WorkshopDesk`).
func build_server(site_id: StringName, gpu_id: StringName, count: int, day: int, tick: int) -> String:
	var refusal: String = server_refusal(site_id, gpu_id, count)
	if not refusal.is_empty():
		return refusal
	var gpu: GpuSpec = data.gpus.find(gpu_id)
	var price: int = server_price_cents(gpu, count, day)
	if not ledger.can_afford(price):
		return "Pas assez d'argent : il faut %s." % Money.format(price)
	var deployment: Deployment = add_server(site_id, gpu, count, price)
	ledger.debit(price, &"infra", "Matériel : %s" % deployment.name, tick)
	stats.invested_cents += price
	return ""


## Branche une machine finie (déjà payée) dans un lieu.
func add_server(site_id: StringName, gpu: GpuSpec, count: int, price_cents: int, fail_factor: float = 1.0) -> Deployment:
	var deployment: Deployment = ServerShop.build(infra, data.infra.find_site(site_id), gpu, count, price_cents)
	deployment.fail_factor = fail_factor
	_deployments.append(deployment)
	stats.servers_built += 1
	return deployment


## Revend un serveur acheté (à moitié prix, le marché de l'occasion est cruel).
func sell_server(deployment_id: StringName, tick: int) -> String:
	var deployment: Deployment = find_deployment(deployment_id)
	if deployment == null or not deployment.is_bought():
		return "Ce serveur ne vous appartient pas (ou c'est le PC du garage, et on ne vend pas un ami)."
	for contract: Contract in active_contracts():
		if contract.deployment_id == deployment_id:
			return "Un contrat tourne encore sur %s : déplacez-le ou résiliez-le d'abord." % deployment.name
	var product: String = products.product_on(deployment_id, data.products)
	if not product.is_empty():
		return "%s tourne sur %s : coupez-le ou changez-le de machine d'abord." % [product, deployment.name]
	var resale: int = ServerShop.resale_cents(data.infra, deployment)
	if resale > 0:
		ledger.credit(resale, &"infra", "Revente : %s" % deployment.name, tick)
		stats.invested_cents = maxi(0, stats.invested_cents - resale)
	agents.orphan(deployment.id)
	store.orphan(deployment.id)
	_deployments.erase(deployment)
	return ""


## SLA prévu pour un contrat s'il était (ou est) servi par ce déploiement.
func predict(contract: Contract, deployment_id: StringName) -> SlaResult:
	return _predict(contract, deployment_id, null)


## Contrats en cours sur cette machine qui tiennent aujourd'hui mais lâcheraient
## si l'on y signait aussi `offer` (plus de charge, plus de cache KV).
func would_break(offer: Contract, deployment_id: StringName) -> Array[Contract]:
	var broken: Array[Contract] = []
	for other: Contract in active_contracts():
		if other != offer and other.deployment_id == deployment_id and predict(other, deployment_id).ok \
				and not _predict(other, deployment_id, offer).ok:
			broken.append(other)
	return broken


## SLA de `contract` sur la machine, avec tous ses contrats en cours et, en plus,
## l'offre `extra` si elle n'est pas nulle. Les contrats partagent débit et mémoire.
func _predict(contract: Contract, deployment_id: StringName, extra: Contract) -> SlaResult:
	var deployment: Deployment = find_deployment(deployment_id)
	var load: int = 0
	var kv_tokens: int = 0
	var counted: Array[Contract] = [contract]
	if extra != null and extra != contract:
		counted.append(extra)
	for other: Contract in active_contracts():
		if other.deployment_id == deployment_id and not other in counted:
			counted.append(other)
	for counted_contract: Contract in counted:
		load += counted_contract.workload.concurrent_requests
		kv_tokens += counted_contract.workload.concurrent_requests * counted_contract.workload.context_tokens()
	load += products.load_slots_on(deployment_id) + side_load_slots(deployment_id)
	kv_tokens += products.kv_tokens_on(deployment_id, data.products) + side_kv_tokens(deployment_id)
	return SlaCheck.evaluate(contract, deployment, load, data, find_model(deployment.model_id), kv_tokens)


# --- Actions du joueur --------------------------------------------------------

## Charge un modèle sur un déploiement. Renvoie une erreur lisible, ou "".
func deploy(deployment_id: StringName, model_id: StringName, quant_id: StringName) -> String:
	var deployment: Deployment = find_deployment(deployment_id)
	if deployment == null:
		return "Machine inconnue."
	if find_model(model_id) == null:
		return "Modèle inconnu."
	if data.quantizations.find(quant_id) == null:
		return "Quantification inconnue."
	deployment.model_id = model_id
	deployment.quant_id = quant_id
	return ""


## Charge un modèle sur tous les serveurs possédés d'un lieu d'un coup.
func deploy_site(site_id: StringName, model_id: StringName, quant_id: StringName) -> SiteDeploy:
	return SiteDeploy.run(self, site_id, model_id, quant_id)


func accept(contract_id: int, deployment_id: StringName) -> String:
	var contract: Contract = find_contract(contract_id)
	if contract == null or not contract.is_offer():
		return "Cette offre n'est plus disponible."
	if find_deployment(deployment_id) == null:
		return "Machine inconnue."
	contract.status = Contract.Status.ACTIVE
	contract.deployment_id = deployment_id
	stats.contracts_signed += 1
	return ""


## Loue un serveur : paie les frais d'installation et ajoute la machine.
func rent_server(offer_id: StringName, day: int, tick: int) -> String:
	var offer: ServerOffer = _find_offer(offer_id)
	if offer == null:
		return "Cette offre n'existe pas (ou plus)."
	if is_bankrupt():
		return "Une entreprise en faillite ne loue plus rien."
	if offer.min_tier > tier.index:
		return "Serveur réservé au palier « %s » : il faut avoir gagné %s." % [
			data.tiers.at(offer.min_tier).name, Money.format(data.tiers.at(offer.min_tier).min_cash_cents)]
	var price: int = rent_price_cents(offer, day)
	var setup: int = roundi(offer.setup_fee_cents * events.multiplier(&"rent_multiplier", day))
	if not ledger.can_afford(setup + price):
		return "Pas assez d'argent : il faut %s (installation et premier jour)." % Money.format(setup + price)
	var provider: Provider = data.providers.find(offer.provider_id)
	var deployment: Deployment = RentalDesk.open(offer, provider, _next_rental_number, day, rng, price)
	_next_rental_number += 1
	_deployments.append(deployment)
	if setup > 0:
		ledger.debit(setup, &"hosting", "Installation : %s" % deployment.name, tick)
	return ""


## Loyer d'une offre si on la signe ce jour-là (une pénurie le fait monter).
func rent_price_cents(offer: ServerOffer, day: int) -> int:
	return roundi(offer.price_per_day_cents * events.multiplier(&"rent_multiplier", day))


## Rend un serveur loué. Impossible tant qu'un contrat tourne dessus.
func release_server(deployment_id: StringName) -> String:
	var deployment: Deployment = find_deployment(deployment_id)
	if deployment == null or not deployment.is_rented():
		return "Ce serveur n'est pas loué."
	for contract: Contract in active_contracts():
		if contract.deployment_id == deployment_id:
			return "Un contrat tourne encore sur %s : déplacez-le ou résiliez-le d'abord." % deployment.name
	var product: String = products.product_on(deployment_id, data.products)
	if not product.is_empty():
		return "%s tourne sur %s : coupez-le ou changez-le de machine d'abord." % [product, deployment.name]
	agents.orphan(deployment.id)
	store.orphan(deployment.id)
	_deployments.erase(deployment)
	return ""


## Déplace un contrat en cours vers une autre machine.
func move_contract(contract_id: int, deployment_id: StringName) -> String:
	var contract: Contract = find_contract(contract_id)
	if contract == null or not contract.is_active():
		return "Ce contrat n'est pas en cours."
	if find_deployment(deployment_id) == null:
		return "Machine inconnue."
	contract.deployment_id = deployment_id
	return ""


func take_loan(offer_id: StringName, tick: int) -> String:
	if is_bankrupt():
		return "La banque ne prête pas aux entreprises en faillite. Elle a ses principes."
	return loans.take(data.loans.find(offer_id), reputation.value(), ledger, tick)


func _find_offer(offer_id: StringName) -> ServerOffer:
	for provider: Provider in data.providers.all():
		var offer: ServerOffer = provider.find_offer(offer_id)
		if offer != null:
			return offer
	return null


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

## Valide les objectifs atteints (après une action ou en fin de journée).
func check_goals(day: int, tick: int) -> Array[GoalDef]:
	if sandbox:
		return []
	return goals.check(self, day, tick)


## Trophées débloqués depuis le dernier appel (aucun en mode Sandbox).
func check_achievements(day: int) -> Array[AchievementDef]:
	if sandbox:
		return []
	return achievements.check(self, data.achievements, day)


## Offres du premier jour de partie.
func open_first_day(day: int) -> int:
	staff.refresh_candidates(data.staff, tier.index, day)
	return _generate_offers(day)


## Publie un post du joueur sur Pioupiou le jour `day` ("" si c'est fait).
func post_on_feed(id: StringName, day: int) -> String:
	if is_bankrupt():
		return "L'entreprise est en faillite : plus personne ne lit vos posts."
	return feed.post_as_player(data.feed, self, id, day)


## Multiplicateur des mégaprojets achetés et des étages du Gratte-Cloud, et de ce que les
## agents IA ont apporté la veille (offres, paie, électricité, labo).
func megaproject_factor(effect: StringName) -> float:
	return megaprojects.factor(data.megaprojects, effect) * agents.factor(effect) \
			* tower.factor(data.tower, effect)


## Tokens de contexte gardés en mémoire sur une machine : contrats, produits, agents.
func kv_tokens_on(deployment_id: StringName) -> int:
	var total: int = products.kv_tokens_on(deployment_id, data.products) + side_kv_tokens(deployment_id)
	for contract: Contract in active_contracts():
		if contract.deployment_id == deployment_id:
			total += contract.workload.concurrent_requests * contract.workload.context_tokens()
	return total


## Achète un mégaprojet de fin de partie. Renvoie l'erreur, ou "".
func buy_megaproject(id: StringName, tick: int) -> String:
	return megaprojects.buy(self, id, tick)


## Achète un article dans une boutique de la rue.
func buy_street_item(shop_id: StringName, item_id: StringName, day: int, tick: int) -> StreetOutcome:
	return street.buy(self, shop_id, item_id, day, tick)


## Répond à un mail qui propose des choix (la saga Alibubba, une offre de rachat).
func answer_mail(mail_id: int, choice_id: StringName, day: int, tick: int) -> String:
	var mail: MailMessage = mailbox.find(mail_id)
	if mail != null and not mail.acquisition_buyer.is_empty():
		return acquisitions.answer(data.acquisitions, self, mail, choice_id, day, tick)
	if mail == null or mail.saga_chapter.is_empty():
		return "Ce mail n'attend pas de réponse."
	return saga.answer(self, mail, choice_id, day, tick)


# --- Levées de fonds -----------------------------------------------------------

## Pitch devant un investisseur pour la prochaine levée.
func pitch(investor_id: StringName, style_id: StringName, day: int, tick: int) -> PitchOutcome:
	var outcome: PitchOutcome = funding.pitch(self, investor_id, style_id, day, tick)
	if outcome.success:
		var investor: Investor = data.funding.find_investor(investor_id)
		mailbox.add(MailWriter.funding_mail(investor, data.funding, funding, outcome, day))
	return outcome


func _hype_gain(completed: int, released_model: bool, season_rank: int) -> float:
	var gain: float = completed * data.funding.hype_per_completed_contract + staff_effects().value(StaffEffects.HYPE_PER_DAY)
	if released_model:
		gain += data.funding.hype_per_model_release
	if season_rank >= 1 and season_rank <= 3:
		gain += data.funding.hype_per_season_podium
	return gain


# --- Équipe -------------------------------------------------------------------

func staff_effects() -> StaffEffects:
	return staff.effects(data.staff)


## Embauche un candidat de la semaine (son palier doit être atteint).
func hire(candidate_id: int, day: int) -> String:
	var candidate: Employee = staff.find_candidate(candidate_id)
	if candidate != null:
		var role: StaffRole = data.staff.find_role(candidate.role_id)
		if role != null and role.min_tier > tier.index:
			return "Ce profil attend une boîte plus grosse (palier %d)." % (role.min_tier + 1)
	var error: String = staff.hire(candidate_id, data.staff, day)
	if error.is_empty():
		stats.staff_hired += 1
	return error


func fire(employee_id: int, tick: int) -> String:
	var error: String = staff.fire(employee_id, data.staff, ledger, tick)
	if error.is_empty():
		stats.staff_fired += 1
	return error


## Fête d'équipe : remonte le moral, coûte des pizzas (plus chères en grandissant).
func throw_party(day: int, tick: int) -> String:
	var error: String = staff.throw_party(data.staff, ledger, day, tick, data.events.cash_scale(tier.index), sandbox)
	if error.is_empty():
		stats.parties_thrown += 1
	return error


func party_cost_cents() -> int:
	return staff.party_cost_cents(data.staff, data.events.cash_scale(tier.index))


## Grappe d'entraînement par son identifiant : une grappe louée, ou vos
## serveurs achetés libres ce jour-là (null s'il n'y en a aucun).
func training_cluster(cluster_id: StringName) -> TrainingCluster:
	if cluster_id == OwnCluster.ID:
		return data.training.own_cluster.build(self)
	return data.training.find_cluster(cluster_id)


## Multiplie la vitesse d'entraînement du labo (chercheurs et chercheuses).
func lab_speed_multiplier() -> float:
	return maxf(0.1, 1.0 + staff_effects().value(StaffEffects.LAB_SPEED)) * street.lab_factor() \
			* megaproject_factor(&"lab_speed")


## Clôt la journée `day` : règle les contrats, paie les charges, renouvelle les offres.
func end_day(day: int, tick: int) -> DayReport:
	var report: DayReport = DayReport.new()
	report.day = day
	var reputation_before: float = reputation.value()
	RentalDesk.roll_outages(_deployments, data.providers, rng, day, report, outage_multipliers(day))
	events.roll(self, day, tick, report)
	events.apply_outages(_deployments, day)
	for failed: Deployment in ServerShop.roll_failures(_deployments, data.infra, infra, outage_multiplier() * street.outage_factor(), report):
		var repair: int = ServerShop.repair_cents(data.infra, failed)
		if repair > 0:
			ledger.debit(repair, &"repair", "Réparation : %s" % failed.name, tick)
			report.add_expense(repair, "Réparation %s : %s" % [failed.name, Money.format_signed(-repair)])
	for deployment: Deployment in rentals():
		if deployment.is_down():
			var provider: Provider = data.providers.find(deployment.rental.provider_id)
			if provider != null:
				mailbox.add(MailWriter.outage_mail(provider, deployment, day, mail_rng))
	var completed_before: int = stats.contracts_completed
	_sla_loss_left = settings.max_sla_reputation_loss_per_day
	_sla_gain_left = settings.max_sla_reputation_gain_per_day
	for contract: Contract in active_contracts():
		_settle(contract, day, tick, report)
	products.end_day(self, tick, report)
	agents.end_day(self, tick, report)
	store.end_day(self, day, tick, report)
	robots.end_day(self, day, tick, report)
	tower.end_day(self, day, tick, report)
	_pay_fixed_costs(day, tick, report)
	RentalDesk.charge(_deployments, data.providers, rng, ledger, tick, report)
	RentalDesk.clear_outages(_deployments)
	loans.pay_day(ledger, tick, report)
	staff.end_day(data.staff, ledger, reputation, tick, report, data.events.cash_scale(tier.index))
	street.end_day(day + 1)
	var released: ModelSpec = lab.advance(self, day, tick, report)
	market.end_day(self, data, day, report)
	saga.sync_hire(data.saga, staff)
	var saga_mail: MailMessage = saga.tick(data.saga, day)
	if saga_mail != null:
		mailbox.add(saga_mail)
		report.lines.append("Mail · %s : %s" % [saga_mail.from_name, saga_mail.subject])
	acquisitions.end_day(data.acquisitions, self, day, report)
	if market.season.is_last_day(day):
		mailbox.add(MailWriter.season_mail(market.last_season_lines, day))
	elif (day + 1) % GAZETTE_EVERY_DAYS == 0 and not market.news.is_empty():
		mailbox.add(MailWriter.gazette_mail(market.news, day))
	if sandbox:
		_top_up_sandbox(tick)
	funding.end_day(data.funding, reputation.value(), _hype_gain(stats.contracts_completed - completed_before,
			released != null, report.season_rank), report)
	tier.check(tier_progress_cents(), data.tiers, report)
	if report.tier_reached >= 0:
		mailbox.add(MailWriter.tier_mail(data.tiers.at(report.tier_reached), day))
	var tip: MailMessage = FeatureTips.end_day(self, day)
	if tip != null:
		report.lines.append("Mail · %s : %s" % [tip.from_name, tip.subject])
	stats.days_played = maxi(stats.days_played, day + 1)
	stats.record_season_rank(report.season_rank, funding.is_public)
	stats.outages += report.outages
	challenges.end_day(data.challenges, self, day, tick, report)
	for goal: GoalDef in check_goals(day, tick):
		report.goals_completed.append(goal)
		report.lines.append("Objectif atteint : %s (%s)." % [goal.title, goal.reward_text()])
		report.victory = report.victory or goal.victory
	report.bankrupt = not sandbox and bankruptcy.check(ledger.balance_cents())
	report.days_in_red = bankruptcy.days_in_red
	if report.bankrupt:
		report.lines.append("Faillite : la trésorerie est restée dans le rouge plus de %d jours." % bankruptcy.grace_days)
	elif report.days_in_red > 0:
		report.lines.append("Trésorerie négative : faillite dans %d jour%s si rien ne change." % [
			bankruptcy.days_left() + 1, "s" if bankruptcy.days_left() > 0 else ""])
	for contract: Contract in offers():
		if contract.offer_expires_day <= day:
			contract.status = Contract.Status.EXPIRED
	_prune_finished()
	staff.refresh_candidates(data.staff, tier.index, day + 1)
	report.new_offers = _generate_offers(day + 1)
	report.reputation_delta = reputation.value() - reputation_before
	feed.end_day(data.feed, self, report, day)
	return report


## Multiplie les chances de panne (serveurs loués et achetés) : l'équipe MLOps les réduit.
func outage_multiplier() -> float:
	return staff_effects().outage_factor() * megaproject_factor(&"outage")


## Multiplicateur de pannes de chaque hébergeur pour la journée `day`.
func outage_multipliers(day: int) -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {}
	var base: float = outage_multiplier() * street.outage_factor()
	for provider: Provider in data.providers.all():
		result[provider.id] = base * (saga.outage_factor(day) if provider.id == data.saga.provider_id else 1.0)
	return result


func _settle(contract: Contract, day: int, tick: int, report: DayReport) -> void:
	var result: SlaResult = predict(contract, contract.deployment_id)
	contract.last_result = result
	contract.days_served += 1
	if result.ok:
		report.contracts_met += 1
		var pay: int = roundi(contract.daily_pay_cents * events.multiplier(&"pay_multiplier", day) * megaproject_factor(&"pay")
				* (1.0 + staff_effects().value(StaffEffects.PAY_BONUS)))
		ledger.credit(pay, &"contract", "Contrat : %s" % contract.client_name, tick)
		report.add_income(pay, "%s : SLA tenu, %s" % [contract.client_name, Money.format_signed(pay)])
		_sla_gain_left -= reputation.change(minf(settings.reputation_per_good_day, _sla_gain_left))
	else:
		report.contracts_failed += 1
		contract.days_failed += 1
		if contract.penalty_cents > 0:
			ledger.debit(contract.penalty_cents, &"penalty", "Pénalité SLA : %s" % contract.client_name, tick)
		report.add_expense(contract.penalty_cents, "%s : SLA raté (%s), %s" % [contract.client_name, result.summary(), Money.format_signed(-contract.penalty_cents)])
		_sla_loss_left += reputation.change(maxf(settings.reputation_per_bad_day, -_sla_loss_left))
	if contract.days_remaining() <= 0:
		contract.status = Contract.Status.COMPLETED
		stats.contracts_completed += 1
		_sla_gain_left -= reputation.change(minf(settings.reputation_contract_completed, maxf(0.0, _sla_gain_left)))
		report.lines.append("%s : contrat terminé." % contract.client_name)


func _pay_fixed_costs(day: int, tick: int, report: DayReport) -> void:
	if settings.rent_per_day_cents > 0:
		ledger.debit(settings.rent_per_day_cents, &"rent", "Loyer du garage", tick)
		report.add_expense(settings.rent_per_day_cents, "Loyer du garage : %s" % Money.format_signed(-settings.rent_per_day_cents))
	for deployment: Deployment in _deployments:
		var cost: int = roundi(deployment.electricity_cents_per_day(settings.electricity_eur_per_kwh)
				* site_pue(deployment) * events.multiplier(&"electricity_multiplier", day) * megaproject_factor(&"electricity"))
		if cost > 0:
			ledger.debit(cost, &"power", "Électricité : %s" % deployment.name, tick)
			report.add_expense(cost, "Électricité %s : %s" % [deployment.name, Money.format_signed(-cost)])
	for site_id: StringName in infra.sites:
		var site: SiteDef = data.infra.find_site(site_id)
		if site != null and site.upkeep_cents_per_day > 0:
			ledger.debit(site.upkeep_cents_per_day, &"infra", "Entretien : %s" % site.name, tick)
			report.add_expense(site.upkeep_cents_per_day, "Entretien %s : %s" % [site.name, Money.format_signed(-site.upkeep_cents_per_day)])


func _generate_offers(day: int) -> int:
	var expected: float = (settings.offers_per_day(reputation.value()) + tier.current(data.tiers).offers_bonus
			+ staff_effects().value(StaffEffects.OFFERS_BONUS)) \
			* events.multiplier(&"offers_multiplier", day) * megaproject_factor(&"offers")
	var count: int = int(expected) + (1 if rng.chance(expected - int(expected)) else 0)
	var room: int = settings.max_open_offers - offers().size()
	count = mini(count, room)
	var available: Array[ClientProfile] = data.clients.available_at(reputation.value())
	var created: int = 0
	for i: int in count:
		var client: ClientProfile = ContractGenerator.pick_client(available, rng)
		if client == null:
			break
		var contract: Contract = ContractGenerator.generate(client, _next_contract_id, day, rng)
		_contracts.append(contract)
		var template: MailTemplate = data.mail.find(client.id)
		if template != null:
			mailbox.add(MailWriter.offer_mail(contract, template, data.benches.find(contract.bench_id).name, day, mail_rng))
		_next_contract_id += 1
		created += 1
	return created


func _prune_finished() -> void:
	var finished: Array[Contract] = finished_contracts()
	var excess: int = finished.size() - MAX_FINISHED_KEPT
	for i: int in excess:
		_contracts.erase(finished[i])
