class_name Products
extends RefCounted
## Les produits vendus en direct : l'API au token et le chatbot à abonnements.
## Chacun tourne sur une machine de l'entreprise, qu'il partage avec les
## contrats : sa charge ralentit les contrats, et inversement.
##
## Chaque soir : demande du jour, vérification des machines avec toute leur
## charge, encaissement ou départs, puis un éventuel coup du sort.

const RNG_SALT: int = 0x0AB1
const API: StringName = ProductEvent.PRODUCT_API
const CHAT: StringName = ProductEvent.PRODUCT_CHAT

var api: ApiService = ApiService.new()
var chat: ChatService = ChatService.new()
var rng: RngService


static func create(settings: ProductSettings, seed_value: int) -> Products:
	var products: Products = Products.new()
	products.rng = RngService.new(seed_value ^ RNG_SALT)
	products.api.price_cents = settings.api.default_price_cents
	products.chat.price_cents = settings.chat.default_price_cents
	products.chat.free_quota = settings.chat.default_free_quota
	return products


# --- Lecture ------------------------------------------------------------------

## Nom du produit en ligne sur cette machine, ou "".
func product_on(deployment_id: StringName, settings: ProductSettings) -> String:
	if api.online and api.deployment_id == deployment_id:
		return settings.api.name
	if chat.online and chat.deployment_id == deployment_id:
		return settings.chat.name
	return ""


## Requêtes simultanées que les produits imposent à cette machine.
func load_slots_on(deployment_id: StringName) -> int:
	var total: int = 0
	if api.online and api.deployment_id == deployment_id:
		total += api.load_slots
	if chat.online and chat.deployment_id == deployment_id:
		total += chat.load_slots
	return total


## Tokens de contexte que les produits gardent en mémoire sur cette machine.
func kv_tokens_on(deployment_id: StringName, settings: ProductSettings) -> int:
	var total: int = 0
	if api.online and api.deployment_id == deployment_id:
		total += api.load_slots * settings.api.tokens_per_request()
	if chat.online and chat.deployment_id == deployment_id:
		total += chat.load_slots * settings.chat.tokens_per_message()
	return total


## Revenu quotidien attendu : la dernière journée de l'API et les abonnements en cours.
func daily_revenue_cents() -> int:
	return (api.last_revenue_cents if api.online else 0) + chat.daily_revenue_cents()


# --- Actions du joueur --------------------------------------------------------

func launch(company: Company, product: StringName, deployment_id: StringName) -> String:
	var settings: ProductSettings = company.data.products
	var min_tier: int = settings.api.min_tier if product == API else settings.chat.min_tier
	var name: String = settings.api.name if product == API else settings.chat.name
	if company.is_bankrupt():
		return "Une entreprise en faillite ne lance plus de produit."
	if min_tier > company.tier.index:
		return "%s demande le palier « %s »." % [name, company.data.tiers.at(min_tier).name]
	var deployment: Deployment = company.find_deployment(deployment_id)
	if deployment == null:
		return "Machine inconnue."
	if not deployment.is_serving():
		return "Déployez d'abord un modèle sur %s (GPU Manager)." % deployment.name
	if product == API:
		api.online = true
		api.deployment_id = deployment_id
	else:
		chat.online = true
		chat.deployment_id = deployment_id
	return ""


## Coupe un produit : ses utilisateurs restent inscrits, mais plus rien n'est servi ni facturé.
func stop(product: StringName) -> String:
	var service_online: bool = api.online if product == API else chat.online
	if not service_online:
		return "Ce produit n'est pas en ligne."
	if product == API:
		api.online = false
		api.load_slots = 0
	else:
		chat.online = false
		chat.load_slots = 0
	return ""


func set_api_price(settings: ProductSettings, price_cents: int) -> String:
	if not price_cents in settings.api.price_steps_cents:
		return "Prix non proposé."
	api.price_cents = price_cents
	return ""


func set_api_quota(settings: ProductSettings, quota: int) -> String:
	if not quota in settings.api.quota_steps:
		return "Quota non proposé."
	api.quota = quota
	return ""


func set_chat_price(settings: ProductSettings, price_cents: int) -> String:
	if not price_cents in settings.chat.price_steps_cents:
		return "Prix non proposé."
	chat.price_cents = price_cents
	return ""


func set_chat_quota(settings: ProductSettings, quota: int) -> String:
	if not quota in settings.chat.free_quota_steps:
		return "Quota non proposé."
	chat.free_quota = quota
	return ""


# --- Temps --------------------------------------------------------------------

func end_day(company: Company, tick: int, report: DayReport) -> void:
	var settings: ProductSettings = company.data.products
	if not api.online and not chat.online:
		return
	var appeal: float = ProductMarket.appeal(company.reputation.value(), company.funding.hype)
	var tier_index: int = company.tier.index
	if api.online:
		api.plan(settings.api, settings, quality_on(company, api.deployment_id), appeal, tier_index)
	if chat.online:
		chat.plan(settings.chat, settings, quality_on(company, chat.deployment_id), appeal, tier_index)
	if api.online:
		var result: SlaResult = _check(company, api.deployment_id, settings.api.prompt_tokens, settings.api.output_tokens,
				settings.api.min_stream_tps, settings.api.max_response_s)
		api.settle(settings.api, result, company.ledger, company.reputation, tick, report)
		api.record_history(settings.history_days)
	if chat.online:
		var result: SlaResult = _check(company, chat.deployment_id, settings.chat.prompt_tokens, settings.chat.output_tokens,
				settings.chat.min_stream_tps, settings.chat.max_response_s)
		chat.settle(settings.chat, result, company.ledger, company.reputation, tick, report)
		chat.record_history(settings.history_days)
	_roll_events(settings, tier_index, report)


## Qualité du modèle servi par cette machine (score moyen sur les benchs).
func quality_on(company: Company, deployment_id: StringName) -> float:
	var deployment: Deployment = company.find_deployment(deployment_id)
	if deployment == null or not deployment.is_serving():
		return 0.0
	return ProductMarket.quality(company.find_model(deployment.model_id),
			company.data.quantizations.find(deployment.quant_id), company.data)


## Vérifie la machine avec toute sa charge : contrats et produits.
func _check(company: Company, deployment_id: StringName, prompt_tokens: int, output_tokens: int,
		min_stream_tps: float, max_response_s: float) -> SlaResult:
	var deployment: Deployment = company.find_deployment(deployment_id)
	var concurrent: int = load_slots_on(deployment_id) + company.agents.load_slots_on(company.data.agents, deployment_id)
	var kv_tokens: int = kv_tokens_on(deployment_id, company.data.products) + company.agents.kv_tokens_on(company.data.agents, deployment_id)
	for contract: Contract in company.active_contracts():
		if contract.deployment_id == deployment_id:
			concurrent += contract.workload.concurrent_requests
			kv_tokens += contract.workload.concurrent_requests * contract.workload.context_tokens()
	var model: ModelSpec = company.find_model(deployment.model_id) if deployment != null else null
	return ServiceLevel.evaluate(deployment, model, company.data, concurrent, kv_tokens,
			prompt_tokens, output_tokens, min_stream_tps, max_response_s)


func _roll_events(settings: ProductSettings, tier_index: int, report: DayReport) -> void:
	for event: ProductEvent in settings.events:
		var service_online: bool = api.online if event.product == API else chat.online
		if not service_online or not rng.chance(event.chance):
			continue
		apply_event(event, tier_index)
		report.lines.append(Provider.pick_line(event.lines, rng))
		return


func apply_event(event: ProductEvent, tier_index: int) -> void:
	var amount: float = event.value * (1 + maxi(tier_index, 0))
	match event.effect:
		ProductEvent.DEVELOPERS:
			api.developers += amount
		ProductEvent.LOSE_DEVELOPERS:
			api.developers *= 1.0 - event.value
		ProductEvent.FREE_USERS:
			chat.free_users += amount
		ProductEvent.PRO_USERS:
			chat.pro_users += amount
		ProductEvent.LOSE_FREE_USERS:
			chat.free_users *= 1.0 - event.value


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"api": api.to_dict(), "chat": chat.to_dict(), "rng": rng.to_dict()}


## Recharge l'état sauvegardé ; un produit dont la machine a disparu est coupé.
func load_dict(data: Dictionary, company: Company) -> void:
	api.load_dict(SaveRead.dict(data, "api"))
	chat.load_dict(SaveRead.dict(data, "chat"))
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	if api.online and company.find_deployment(api.deployment_id) == null:
		stop(API)
	if chat.online and company.find_deployment(chat.deployment_id) == null:
		stop(CHAT)
