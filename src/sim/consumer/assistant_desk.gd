class_name AssistantDesk
extends RefCounted
## Ce qu'on fait des assistants IA grand public : les lancer, changer leur
## prix, les couper, et leur journée (abonnés, charge, encaissement, bêtises).

const STORY_CHANCE: float = 0.15
const MAX_INCIDENT_CHANCE: float = 0.4
const MAX_SKILLS: int = 4


# --- Actions du joueur --------------------------------------------------------

static func launch(company: Company, name: String, persona_id: StringName, skills: Array[StringName],
		deployment_id: StringName, price_cents: int, tick: int, day: int = 0) -> String:
	var settings: AssistantSettings = company.data.consumer.assistants
	var store: ConsumerStore = company.store
	if company.is_bankrupt():
		return "Une entreprise en faillite ne lance plus d'assistant."
	if settings.min_tier > company.tier.index:
		return "Les assistants grand public demandent le palier « %s »." % company.data.tiers.at(settings.min_tier).name
	if settings.find_persona(persona_id) == null:
		return "Choisissez un caractère pour votre assistant."
	for skill_id: StringName in skills:
		if settings.find_skill(skill_id) == null:
			return "Compétence inconnue."
	if skills.size() > MAX_SKILLS:
		return "Pas plus de %d compétences : au-delà, il fait tout mal." % MAX_SKILLS
	if not price_cents in settings.price_steps_cents:
		return "Prix non proposé."
	var deployment: Deployment = company.find_deployment(deployment_id)
	if deployment == null or not deployment.is_serving():
		return "L'assistant a besoin d'une machine qui sert un modèle (GPU Manager)."
	if store.assistants.size() >= settings.max_assistants:
		return "Pas plus de %d assistants : le public confond déjà leurs noms." % settings.max_assistants
	var clean: String = name.strip_edges().left(24)
	if clean.is_empty():
		return "Donnez un nom de marque à votre assistant."
	if not company.sandbox and not company.ledger.can_afford(settings.launch_cents):
		return "Pas assez d'argent : le lancement coûte %s." % Money.format(settings.launch_cents)
	if settings.launch_cents > 0:
		company.ledger.debit(settings.launch_cents, &"consumer", "Lancement de l'assistant « %s »" % clean, tick)
	var assistant: ConsumerAssistant = ConsumerAssistant.new()
	assistant.id = store.next_assistant_id
	store.next_assistant_id += 1
	assistant.name = clean
	assistant.persona_id = persona_id
	assistant.skills = skills.duplicate()
	assistant.deployment_id = deployment_id
	assistant.price_cents = price_cents
	store.assistants.append(assistant)
	if assistant.id == 1:
		company.mailbox.add(ConsumerMail.first_assistant(clean, day))
	return ""


static func set_price(company: Company, assistant_id: int, price_cents: int) -> String:
	var assistant: ConsumerAssistant = company.store.find_assistant(assistant_id)
	if assistant == null:
		return "Assistant inconnu."
	if not price_cents in company.data.consumer.assistants.price_steps_cents:
		return "Prix non proposé."
	assistant.price_cents = price_cents
	return ""


static func set_online(company: Company, assistant_id: int, online: bool) -> String:
	var assistant: ConsumerAssistant = company.store.find_assistant(assistant_id)
	if assistant == null:
		return "Assistant inconnu."
	if online:
		var deployment: Deployment = company.find_deployment(assistant.deployment_id)
		if deployment == null or not deployment.is_serving():
			return "Sa machine ne sert plus de modèle : redéployez-en un d'abord."
	assistant.online = online
	if not online:
		assistant.load_slots = 0
		assistant.last_status = "Hors ligne"
	return ""


static func move(company: Company, assistant_id: int, deployment_id: StringName) -> String:
	var assistant: ConsumerAssistant = company.store.find_assistant(assistant_id)
	var deployment: Deployment = company.find_deployment(deployment_id)
	if assistant == null or deployment == null:
		return "Assistant ou machine inconnu."
	if not deployment.is_serving():
		return "Déployez d'abord un modèle sur %s." % deployment.name
	assistant.deployment_id = deployment_id
	return ""


## Supprime l'assistant : ses abonnés partent, ses gadgets deviennent des briques.
static func remove(company: Company, assistant_id: int) -> String:
	var assistant: ConsumerAssistant = company.store.find_assistant(assistant_id)
	if assistant == null:
		return "Assistant inconnu."
	company.store.assistants.erase(assistant)
	return ""


# --- Temps --------------------------------------------------------------------

static func end_day(company: Company, store: ConsumerStore, tick: int, report: DayReport) -> void:
	var settings: AssistantSettings = company.data.consumer.assistants
	var company_appeal: float = ProductMarket.appeal(company.reputation.value(), company.funding.hype)
	for assistant: ConsumerAssistant in store.assistants:
		if not assistant.online:
			continue
		var deployment: Deployment = company.find_deployment(assistant.deployment_id)
		if deployment == null or not deployment.is_serving():
			assistant.online = false
			assistant.load_slots = 0
			assistant.last_status = "Machine sans modèle : hors ligne"
			continue
		_plan(company, settings, assistant, company_appeal)
	for assistant: ConsumerAssistant in store.assistants:
		if assistant.online:
			_settle(company, settings, store, assistant, tick, report)


static func _plan(company: Company, settings: AssistantSettings, assistant: ConsumerAssistant, company_appeal: float) -> void:
	var quality: float = company.products.quality_on(company, assistant.deployment_id)
	var products: ProductSettings = company.data.products
	var new_users: float = ConsumerMarket.signups(settings, products, assistant, quality, company_appeal, company.tier.index)
	assistant.last_fair_cents = ConsumerMarket.assistant_fair_cents(settings, products, assistant, quality)
	assistant.users += new_users
	assistant.last_signups = roundi(new_users)
	assistant.load_slots = ConsumerMarket.slots(settings, assistant)


static func _settle(company: Company, settings: AssistantSettings, store: ConsumerStore,
		assistant: ConsumerAssistant, tick: int, report: DayReport) -> void:
	var result: SlaResult = _check(company, settings, assistant.deployment_id)
	if not result.ok:
		# Un jour de panne, personne ne peut s'inscrire et la journée est remboursée.
		assistant.users = maxf(0.0, assistant.users - assistant.last_signups)
		assistant.last_signups = 0
	assistant.last_revenue_cents = assistant.daily_revenue_cents() if result.ok else 0
	if assistant.last_revenue_cents > 0:
		company.ledger.credit(assistant.last_revenue_cents, &"consumer", "Assistant « %s » : %d abonnés" % [assistant.name, roundi(assistant.users)], tick)
		report.add_income(assistant.last_revenue_cents, "Assistant « %s » : %d abonnés, %s" % [
				assistant.name, roundi(assistant.users), Money.format_signed(assistant.last_revenue_cents)])
		assistant.earned_cents += assistant.last_revenue_cents
	var price_ratio: float = assistant.price_cents / maxf(assistant.last_fair_cents, 1.0)
	var rate: float = settings.churn * maxf(1.0, price_ratio) + (0.0 if result.ok else settings.failure_churn)
	var gone: float = assistant.users * minf(rate, 1.0)
	assistant.users = maxf(0.0, assistant.users - gone)
	assistant.last_departures = roundi(gone)
	if result.ok:
		assistant.last_status = "En ligne"
	else:
		assistant.last_status = result.summary()
		report.reputation_delta += company.reputation.change(settings.failure_reputation)
		report.lines.append("L'assistant « %s » rame (%s) : %d abonnés résilient." % [assistant.name, assistant.last_status, assistant.last_departures])
	assistant.users_history.append(assistant.users)
	while assistant.users_history.size() > company.data.products.history_days:
		assistant.users_history.remove_at(0)
	if assistant.users >= 1.0 and store.rng.chance(STORY_CHANCE) and not settings.stories.is_empty():
		report.lines.append(_fill(Provider.pick_line(settings.stories, store.rng), assistant, 0))
	_maybe_incident(company, settings, store, assistant, tick, report)


static func _maybe_incident(company: Company, settings: AssistantSettings, store: ConsumerStore,
		assistant: ConsumerAssistant, tick: int, report: DayReport) -> void:
	if assistant.users < 1.0:
		return
	var persona: AssistantPersona = settings.find_persona(assistant.persona_id)
	var quality: float = company.products.quality_on(company, assistant.deployment_id)
	var skill_factor: float = clampf(company.data.products.quality_factor(quality), 0.0, 1.0)
	var chance: float = minf(MAX_INCIDENT_CHANCE, settings.incident_chance * (persona.risk if persona != null else 1.0)
			* (1.0 + 2.0 * (1.0 - skill_factor)))
	if not store.rng.chance(chance):
		return
	var pool: Array[ConsumerIncident] = []
	for skill_id: StringName in assistant.skills:
		var skill: AssistantSkill = settings.find_skill(skill_id)
		if skill != null:
			pool.append_array(skill.incidents)
	if pool.is_empty():
		return
	var incident: ConsumerIncident = pool[store.rng.next_int_range(0, pool.size() - 1)]
	assistant.incidents += 1
	var amount: int = 0
	match incident.effect:
		ConsumerIncident.CASH:
			amount = roundi(absf(incident.value) * Provider.CENTS_PER_EURO * AgentTeam.cash_factor(company))
			company.ledger.debit(amount, &"consumer", "Bêtise de l'assistant « %s »" % assistant.name, tick)
			report.expenses_cents += amount
		ConsumerIncident.REPUTATION:
			report.reputation_delta += company.reputation.change(incident.value)
		ConsumerIncident.USERS:
			assistant.users *= maxf(0.0, 1.0 - incident.value)
		ConsumerIncident.HYPE:
			company.funding.add_hype(incident.value)
	report.lines.append(_fill(Provider.pick_line(incident.lines, store.rng), assistant, amount))


static func _check(company: Company, settings: AssistantSettings, deployment_id: StringName) -> SlaResult:
	var deployment: Deployment = company.find_deployment(deployment_id)
	var model: ModelSpec = company.find_model(deployment.model_id) if deployment != null else null
	return ServiceLevel.evaluate(deployment, model, company.data, company.concurrent_on(deployment_id),
			company.kv_tokens_on(deployment_id), settings.prompt_tokens, settings.output_tokens,
			settings.min_stream_tps, settings.max_response_s)


static func _fill(text: String, assistant: ConsumerAssistant, amount_cents: int) -> String:
	return text.replace("{assistant}", assistant.name).replace("{amount}", Money.format(amount_cents))
