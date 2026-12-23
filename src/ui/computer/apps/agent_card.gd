class_name AgentCard
extends RefCounted
## Carte d'un agent dans AgentOps : son rôle, sa machine, son autonomie, ses
## outils, ce qu'il a fait hier, et les boutons pour le régler ou le couper.


static func create(session: GameSession, agent: Agent, on_message: Callable) -> PanelContainer:
	var settings: AgentSettings = session.data.agents
	var company: Company = session.company
	var role: AgentRole = settings.find_role(agent.role_id)
	var deployment: Deployment = company.find_deployment(agent.deployment_id)
	var color: Color = OsStyle.SUCCESS if agent.active and agent.last_output > 0.0 else (OsStyle.WARNING if agent.active else OsStyle.TEXT_FAINT)
	var card: PanelContainer = OsStyle.accent_card(color)
	card.name = "Agent_%d" % agent.id
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label("« %s »" % agent.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label(role.name if role != null else "?", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label(agent.last_status, OsStyle.SIZE_SMALL, color))
	rows.add_child(header)
	var tool_names: PackedStringArray = []
	for tool_id: StringName in agent.tools:
		var tool: AgentTool = settings.find_tool(tool_id)
		if tool != null:
			tool_names.append(tool.name.to_lower())
	var detail: String = "Sur %s · outils : %s" % [deployment.name if deployment != null else "machine disparue",
			", ".join(tool_names) if not tool_names.is_empty() else "aucun"]
	if role != null:
		detail += " · hier : %s" % AgentEffectText.describe(role, agent.last_output, AgentTeam.cash_factor(company))
	if agent.incidents > 0:
		detail += " · %d bêtise%s" % [agent.incidents, "s" if agent.incidents > 1 else ""]
	rows.add_child(OsStyle.label(detail, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var footer: HBoxContainer = OsStyle.row(6)
	var levels: OptionButton = OsStyle.option_button()
	levels.name = "Autonomy_%d" % agent.id
	for level: AgentAutonomy in settings.autonomy:
		levels.add_item(level.name)
		if level.id == agent.autonomy_id:
			levels.select(levels.item_count - 1)
	levels.item_selected.connect(func(index: int) -> void:
		var error: String = session.set_agent_autonomy(agent.id, settings.autonomy[index].id)
		on_message.call(error if not error.is_empty() else "« %s » passe en %s." % [agent.name, settings.autonomy[index].name.to_lower()],
				not error.is_empty()))
	footer.add_child(levels)
	footer.add_child(OsStyle.spacer())
	var toggle: Button = OsStyle.button("Mettre en pause" if agent.active else "Relancer", not agent.active)
	toggle.name = "Toggle_%d" % agent.id
	toggle.pressed.connect(func() -> void:
		var error: String = session.set_agent_active(agent.id, not agent.active)
		on_message.call(error if not error.is_empty() else ("« %s » est en pause." % agent.name if not agent.active
				else "« %s » reprend le travail." % agent.name), not error.is_empty()))
	footer.add_child(toggle)
	var remove: Button = OsStyle.button("Débrancher")
	remove.name = "Remove_%d" % agent.id
	remove.pressed.connect(func() -> void:
		var error: String = session.remove_agent(agent.id)
		on_message.call(error if not error.is_empty() else "« %s » est débranché. Ses derniers mots : « je reviendrai »." % agent.name,
				not error.is_empty()))
	footer.add_child(remove)
	rows.add_child(footer)
	return card
