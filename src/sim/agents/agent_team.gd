class_name AgentTeam
extends RefCounted
## Les agents IA de l'entreprise (appli AgentOps). Chaque agent tourne sur une
## machine du joueur et y prend de la place (requêtes et mémoire), comme un
## contrat. Chaque soir il travaille selon la qualité du modèle servi, son
## autonomie et ses outils : il rapporte de l'argent, de la hype, ou améliore
## un multiplicateur de la boîte (offres, paie, électricité, labo) pour le
## lendemain. Et il fait parfois des bêtises, surtout en mode YOLO.

const RNG_SALT: int = 0x0A6E
const STORY_CHANCE: float = 0.2
const MAX_INCIDENT_CHANCE: float = 0.5

var agents: Array[Agent] = []
var rng: RngService
var _next_id: int = 1
## Multiplicateurs gagnés la veille, par effet.
var _factors: Dictionary[StringName, float] = {}


static func create(seed_value: int) -> AgentTeam:
	var team: AgentTeam = AgentTeam.new()
	team.rng = RngService.new(seed_value ^ RNG_SALT)
	return team


# --- Lecture ------------------------------------------------------------------


## Numéro du prochain agent (les agents lancés depuis le début, plus un).
func next_id() -> int:
	return _next_id

func find(agent_id: int) -> Agent:
	for agent: Agent in agents:
		if agent.id == agent_id:
			return agent
	return null


func active_count() -> int:
	return agents.filter(func(agent: Agent) -> bool: return agent.active).size()


## Requêtes simultanées que les agents imposent à cette machine.
func load_slots_on(settings: AgentSettings, deployment_id: StringName) -> int:
	var total: int = 0
	for agent: Agent in agents:
		if agent.active and agent.deployment_id == deployment_id:
			total += settings.slots_per_agent
	return total


func kv_tokens_on(settings: AgentSettings, deployment_id: StringName) -> int:
	return load_slots_on(settings, deployment_id) * settings.context_tokens


## Multiplicateur gagné hier pour cet effet (1 sans agent).
func factor(effect: StringName) -> float:
	return _factors.get(effect, 1.0)


## Échelle des montants selon le palier : la racine de celle des événements,
## pour qu'un agent pèse moins qu'un gros contrat chez les grands.
static func cash_factor(company: Company) -> float:
	return sqrt(company.data.events.cash_scale(company.tier.index))


func random_name(settings: AgentSettings) -> String:
	return Provider.pick_line(settings.names, rng) if not settings.names.is_empty() else "Agent"


## Rendement prévu d'un agent : qualité du modèle servi × autonomie × outils.
func expected_output(company: Company, agent: Agent) -> float:
	var settings: AgentSettings = company.data.agents
	var role: AgentRole = settings.find_role(agent.role_id)
	var level: AgentAutonomy = settings.find_autonomy(agent.autonomy_id)
	if role == null or level == null:
		return 0.0
	var bonus: float = 0.0
	for tool_id: StringName in agent.tools:
		var tool: AgentTool = settings.find_tool(tool_id)
		bonus += tool.bonus if tool != null else 0.0
	return role.success(company.products.quality_on(company, agent.deployment_id)) * level.output * (1.0 + bonus)


# --- Actions du joueur --------------------------------------------------------

func launch(company: Company, name: String, role_id: StringName, deployment_id: StringName,
		autonomy_id: StringName, tools: Array[StringName], tick: int) -> String:
	var settings: AgentSettings = company.data.agents
	if settings.find_role(role_id) == null:
		return "Choisissez un rôle pour votre agent."
	if settings.find_autonomy(autonomy_id) == null:
		return "Choisissez un niveau d'autonomie."
	var deployment: Deployment = company.find_deployment(deployment_id)
	if deployment == null or not deployment.is_serving():
		return "L'agent a besoin d'une machine qui sert un modèle (GPU Manager)."
	for tool_id: StringName in tools:
		if settings.find_tool(tool_id) == null:
			return "Outil inconnu."
	if agents.size() >= settings.max_agents:
		return "Pas plus de %d agents : au-delà, ils fondent un syndicat." % settings.max_agents
	if company.is_bankrupt():
		return "Une entreprise en faillite ne lance plus d'agent."
	var clean: String = name.strip_edges().left(32)
	if clean.is_empty():
		return "Donnez un nom à votre agent."
	if not company.sandbox and not company.ledger.can_afford(settings.launch_cents):
		return "Pas assez d'argent : il faut %s." % Money.format(settings.launch_cents)
	if settings.launch_cents > 0:
		company.ledger.debit(settings.launch_cents, &"agents", "Lancement de l'agent « %s »" % clean, tick)
	var agent: Agent = Agent.new()
	agent.id = _next_id
	_next_id += 1
	agent.name = clean
	agent.role_id = role_id
	agent.deployment_id = deployment_id
	agent.autonomy_id = autonomy_id
	agent.tools = tools.duplicate()
	agents.append(agent)
	return ""


func set_autonomy(company: Company, agent_id: int, autonomy_id: StringName) -> String:
	var agent: Agent = find(agent_id)
	if agent == null or company.data.agents.find_autonomy(autonomy_id) == null:
		return "Agent ou niveau d'autonomie inconnu."
	agent.autonomy_id = autonomy_id
	return ""


func set_active(agent_id: int, active: bool) -> String:
	var agent: Agent = find(agent_id)
	if agent == null:
		return "Agent inconnu."
	agent.active = active
	if not active:
		agent.last_status = "En pause"
		agent.last_output = 0.0
	return ""


func remove(agent_id: int) -> String:
	var agent: Agent = find(agent_id)
	if agent == null:
		return "Agent inconnu."
	agents.erase(agent)
	return ""


## Une machine vendue ou rendue : ses agents se mettent en pause.
func orphan(deployment_id: StringName) -> void:
	for agent: Agent in agents:
		if agent.deployment_id == deployment_id:
			agent.active = false
			agent.last_status = "Machine disparue : en pause"


# --- Temps --------------------------------------------------------------------

func end_day(company: Company, tick: int, report: DayReport) -> void:
	var settings: AgentSettings = company.data.agents
	_factors.clear()
	for agent: Agent in agents:
		if not agent.active:
			continue
		if company.find_deployment(agent.deployment_id) == null:
			agent.active = false
			agent.last_status = "Machine disparue : en pause"
			continue
		_work(company, settings, agent, tick, report)


func _work(company: Company, settings: AgentSettings, agent: Agent, tick: int, report: DayReport) -> void:
	var role: AgentRole = settings.find_role(agent.role_id)
	var level: AgentAutonomy = settings.find_autonomy(agent.autonomy_id)
	if role == null or level == null:
		return
	var check: SlaResult = _check(company, settings, agent.deployment_id)
	if not check.ok:
		agent.last_output = 0.0
		agent.last_status = "Bloqué : %s" % check.summary()
		report.lines.append("Agent « %s » à l'arrêt : %s. Il attend en regardant le plafond." % [agent.name, check.summary()])
		return
	var output: float = expected_output(company, agent)
	agent.last_output = output
	agent.last_status = "Au travail (%d %%)" % roundi(output * 100.0)
	match role.effect:
		AgentRole.REVENUE:
			var pay: int = roundi(role.value * output * Provider.CENTS_PER_EURO * cash_factor(company))
			if pay > 0:
				company.ledger.credit(pay, &"agents", "Agent « %s » : %s" % [agent.name, role.name], tick)
				report.add_income(pay, "Agent « %s » (%s) : %s" % [agent.name, role.name.to_lower(), Money.format_signed(pay)])
				agent.earned_cents += pay
		AgentRole.HYPE:
			company.funding.add_hype(role.value * output)
		_:
			_factors[role.effect] = clampf(factor(role.effect) + role.value * output, 0.5, 2.0)
	var tool_cost: int = 0
	for tool_id: StringName in agent.tools:
		var tool: AgentTool = settings.find_tool(tool_id)
		tool_cost += tool.daily_cents if tool != null else 0
	if tool_cost > 0:
		company.ledger.debit(tool_cost, &"agents", "Outils de l'agent « %s »" % agent.name, tick)
		report.expenses_cents += tool_cost
	if rng.chance(STORY_CHANCE) and not role.lines.is_empty():
		report.lines.append(_fill(Provider.pick_line(role.lines, rng), agent, 0))
	_maybe_incident(company, settings, agent, role, level, tick, report)


func _maybe_incident(company: Company, settings: AgentSettings, agent: Agent, role: AgentRole,
		level: AgentAutonomy, tick: int, report: DayReport) -> void:
	var success: float = role.success(company.products.quality_on(company, agent.deployment_id))
	var chance: float = minf(MAX_INCIDENT_CHANCE, AgentSettings.BASE_INCIDENT_CHANCE * level.risk * (1.0 + 2.0 * (1.0 - success)))
	if not rng.chance(chance):
		return
	var pool: Array[AgentIncident] = role.incidents.duplicate()
	for tool_id: StringName in agent.tools:
		var tool: AgentTool = settings.find_tool(tool_id)
		if tool != null:
			pool.append_array(tool.incidents)
	if pool.is_empty():
		return
	var incident: AgentIncident = pool[rng.next_int_range(0, pool.size() - 1)]
	agent.incidents += 1
	var amount: int = 0
	match incident.effect:
		AgentIncident.CASH:
			amount = roundi(absf(incident.value) * Provider.CENTS_PER_EURO * cash_factor(company))
			company.ledger.debit(amount, &"agents", "Bêtise de l'agent « %s »" % agent.name, tick)
			report.expenses_cents += amount
		AgentIncident.REPUTATION:
			report.reputation_delta += company.reputation.change(incident.value)
	report.lines.append(_fill(Provider.pick_line(incident.lines, rng), agent, amount))


## La machine de l'agent tient-elle la charge (contrats, produits, agents) ?
func _check(company: Company, settings: AgentSettings, deployment_id: StringName) -> SlaResult:
	var deployment: Deployment = company.find_deployment(deployment_id)
	var model: ModelSpec = company.find_model(deployment.model_id) if deployment != null else null
	return ServiceLevel.evaluate(deployment, model, company.data, company.concurrent_on(deployment_id),
			company.kv_tokens_on(deployment_id), settings.prompt_tokens, settings.output_tokens,
			settings.min_stream_tps, settings.max_response_s)


static func _fill(text: String, agent: Agent, amount_cents: int) -> String:
	return text.replace("{agent}", "« %s »" % agent.name).replace("{amount}", Money.format(amount_cents))


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var raw: Array[Dictionary] = []
	for agent: Agent in agents:
		raw.append(agent.to_dict())
	var factors: Dictionary = {}
	for effect: StringName in _factors:
		factors[String(effect)] = _factors[effect]
	return {"agents": raw, "next_id": _next_id, "rng": rng.to_dict(), "factors": factors}


func load_dict(data: Dictionary) -> void:
	agents.clear()
	for raw: Dictionary in SaveRead.dicts(data, "agents"):
		agents.append(Agent.from_dict(raw))
	_next_id = SaveRead.int_of(data, "next_id", agents.size() + 1)
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	_factors.clear()
	var factors: Dictionary = SaveRead.dict(data, "factors")
	for effect: Variant in factors:
		if factors[effect] is float or factors[effect] is int:
			_factors[StringName(str(effect))] = float(factors[effect])
