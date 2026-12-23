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
	var line: HBoxContainer = OsStyle.row(14)
	card.add_child(line)
	var face: AgentFace = AgentFace.create(74)
	face.show_agent(agent.role_id, _autonomy_level(settings, agent), agent.active)
	line.add_child(face)
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var header: HBoxContainer = OsStyle.row(10)
	var title: Label = OsStyle.label("« %s »" % agent.name, OsStyle.SIZE_TITLE, OsStyle.TEXT)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	header.add_child(title)
	var role_pill: PanelContainer = UiKit.pill(role.name if role != null else "?", OsAvatar.tint_of(String(agent.role_id)), OsStyle.SIZE_TINY)
	role_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(role_pill)
	header.add_child(OsStyle.spacer())
	var status: Label = OsStyle.label(agent.last_status, OsStyle.SIZE_SMALL, color, true)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(status)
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


static func _autonomy_level(settings: AgentSettings, agent: Agent) -> int:
	for i: int in settings.autonomy.size():
		if settings.autonomy[i].id == agent.autonomy_id:
			return i
	return 0
