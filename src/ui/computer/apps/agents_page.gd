class_name AgentsPage
extends OsAppPage
## Page AgentOps : les agents IA de l'entreprise, qui codent, répondent aux
## clients, démarchent, négocient, comptent, cherchent ou postent à votre
## place, sur vos propres machines.

var _form: AgentLaunchForm


func refresh() -> void:
	if _form != null and _form.get_parent() == self:
		remove_child(_form)
	OsStyle.clear(self)
	var team: AgentTeam = _session.company.agents
	var settings: AgentSettings = _session.data.agents
	var earned: int = 0
	for agent: Agent in team.agents:
		earned += agent.earned_cents
	var tiles: Array[Control] = [
		OsStyle.stat_tile("agents actifs", "%d / %d" % [team.active_count(), settings.max_agents], AgentLaunchForm.COLOR),
		OsStyle.stat_tile("gagné au total", Money.format(earned), OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.AGENTOPS, "Des agents autonomes qui travaillent pour vous, sur vos machines. Plus vous leur laissez la main, plus ils en font. Dans tous les sens.", tiles))
	if _form == null:
		_form = AgentLaunchForm.new()
		_form.bind(_session)
		_form.message.connect(func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	add_child(_form)
	_form.rebuild()
	add_child(OsStyle.section("Vos agents"))
	if team.agents.is_empty():
		add_child(OsStyle.label("Aucun agent. Pour l'instant, c'est encore vous qui faites tout.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	for agent: Agent in team.agents:
		add_child(AgentCard.create(_session, agent, func(text: String, is_error: bool) -> void: message.emit(text, is_error)))
