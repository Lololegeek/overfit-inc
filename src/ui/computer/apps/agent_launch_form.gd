class_name AgentLaunchForm
extends PanelContainer
## Formulaire « Lancer un agent » d'AgentOps : un nom, un rôle, la machine qui
## fait tourner son modèle, un niveau d'autonomie et des outils. L'aperçu dit
## ce qu'il apportera, et rappelle qu'il prend de la place sur la machine.

signal message(text: String, is_error: bool)

const COLOR: Color = Color(0.55, 0.9, 0.55)

var _session: GameSession
var _name: String = ""
var _role_index: int = 0
var _machine_index: int = 0
var _autonomy_index: int = 1
var _tools: Array[StringName] = []
var _face: AgentFace


func bind(session: GameSession) -> void:
	_session = session
	name = "LaunchForm"
	add_theme_stylebox_override("panel", OsStyle.panel(Color(COLOR, 0.06), Color(COLOR, 0.25), 14))


func rebuild() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: AgentSettings = _session.data.agents
	if _name.is_empty():
		_name = company.agents.random_name(settings)
	if _face == null:
		_face = AgentFace.create(190)
	if _face.get_parent() != null:
		_face.get_parent().remove_child(_face)
	var outer: VBoxContainer = OsStyle.column(8)
	add_child(outer)
	outer.add_child(OsStyle.section("Lancer un agent"))
	var layout: HBoxContainer = OsStyle.row(18)
	outer.add_child(layout)
	layout.add_child(_face)
	var rows: VBoxContainer = OsStyle.column(8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(rows)
	var machines: Array[Deployment] = []
	for deployment: Deployment in company.deployments():
		if deployment.is_serving():
			machines.append(deployment)
	if machines.is_empty():
		rows.add_child(OsStyle.label("Un agent a besoin d'un modèle qui tourne : déployez-en un dans GPU Manager.",
				OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
		return
	rows.add_child(_name_row())
	var role_names: Array[String] = []
	for role: AgentRole in settings.roles:
		role_names.append(role.name)
	_role_index = clampi(_role_index, 0, settings.roles.size() - 1)
	rows.add_child(_picker("Role", "Rôle", role_names, _role_index, func(index: int) -> void: _role_index = index))
	var role: AgentRole = settings.roles[_role_index]
	rows.add_child(OsStyle.label(role.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var machine_names: Array[String] = []
	for deployment: Deployment in machines:
		machine_names.append("%s · %s · %d requête(s)" % [deployment.name, company.find_model(deployment.model_id).name,
				company.concurrent_on(deployment.id)])
	_machine_index = clampi(_machine_index, 0, machines.size() - 1)
	rows.add_child(_picker("Machine", "Machine", machine_names, _machine_index, func(index: int) -> void: _machine_index = index))
	var levels: Array[String] = []
	for level: AgentAutonomy in settings.autonomy:
		levels.append(level.name)
	_autonomy_index = clampi(_autonomy_index, 0, settings.autonomy.size() - 1)
	rows.add_child(_picker("Autonomy", "Autonomie", levels, _autonomy_index, func(index: int) -> void: _autonomy_index = index))
	rows.add_child(OsStyle.label(settings.autonomy[_autonomy_index].description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(_tool_row(settings))
	var machine: Deployment = machines[_machine_index]
	_face.show_agent(role.id, _autonomy_index, true, _name)
	var preview_agent: Agent = Agent.new()
	preview_agent.role_id = role.id
	preview_agent.deployment_id = machine.id
	preview_agent.autonomy_id = settings.autonomy[_autonomy_index].id
	preview_agent.tools = _tools
	var output: float = company.agents.expected_output(company, preview_agent)
	var preview: Label = OsStyle.label("Rendement %d %% · %s · prend %d requêtes sur %s · lancement %s" % [
			roundi(output * 100.0), AgentEffectText.describe(role, output, AgentTeam.cash_factor(company)),
			settings.slots_per_agent, machine.name, Money.format(settings.launch_cents)], OsStyle.SIZE_SMALL,
			OsStyle.SUCCESS if output >= 0.6 else OsStyle.WARNING, true)
	preview.name = "Preview"
	rows.add_child(preview)
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	var launch: Button = OsStyle.button("Lancer l'agent", true)
	launch.name = "Launch"
	launch.pressed.connect(func() -> void:
		var error: String = _session.launch_agent(_name, role.id, machine.id, preview_agent.autonomy_id, _tools.duplicate())
		if error.is_empty():
			message.emit("« %s » est en ligne. Il vous promet de ne rien casser. Il ment peut-être." % _name, false)
			_name = ""
		else:
			message.emit(error, true))
	footer.add_child(launch)
	rows.add_child(footer)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_face) and _face.get_parent() == null:
		_face.free()


func _tool_row(settings: AgentSettings) -> HBoxContainer:
	var ids: Array[StringName] = []
	var labels: Array[String] = []
	for tool: AgentTool in settings.tools:
		ids.append(tool.id)
		labels.append("%s (+%d %%)" % [tool.name, roundi(tool.bonus * 100.0)])
	return OsFormRows.checks("Tool", "Outils", ids, labels, _tools, func(id: StringName, on: bool) -> void:
		if on and not _tools.has(id):
			_tools.append(id)
		elif not on:
			_tools.erase(id)
		rebuild(), COLOR)


func _name_row() -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(_caption("Nom"))
	var field: LineEdit = LineEdit.new()
	field.name = "Name"
	field.text = _name
	field.max_length = 32
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", OsStyle.SIZE_SMALL)
	field.text_changed.connect(func(text: String) -> void: _name = text)
	line.add_child(field)
	var dice: Button = OsStyle.button("Au hasard")
	dice.pressed.connect(func() -> void:
		_name = _session.company.agents.random_name(_session.data.agents)
		field.text = _name)
	line.add_child(dice)
	return line


func _picker(node_name: String, caption: String, items: Array[String], selected: int, on_pick: Callable) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(_caption(caption))
	var picker: OptionButton = OsStyle.option_button()
	picker.name = node_name
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.clip_text = true
	for item: String in items:
		picker.add_item(item)
	picker.select(maxi(0, selected))
	picker.item_selected.connect(func(index: int) -> void:
		on_pick.call(index)
		rebuild.call_deferred())
	line.add_child(picker)
	return line


static func _caption(text: String) -> Label:
	var title: Label = OsStyle.label(text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED)
	title.custom_minimum_size.x = 80
	return title
