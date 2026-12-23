class_name AssistantLaunchForm
extends PanelContainer
## Formulaire « Lancer un assistant » de Persona : un nom de marque, un
## caractère, des compétences, une machine et un prix. L'aperçu dit le prix
## juste et la charge prévue avant de se lancer.

signal message(text: String, is_error: bool)

const COLOR: Color = Color(0.96, 0.46, 0.7)

var _session: GameSession
var _name: String = ""
var _persona_index: int = 1
var _skills: Array[StringName] = [&"agenda"]
var _machine_index: int = 0
var _price_index: int = -1


func bind(session: GameSession) -> void:
	_session = session
	name = "LaunchForm"
	add_theme_stylebox_override("panel", OsStyle.panel(Color(COLOR, 0.06), Color(COLOR, 0.25), 14))


func rebuild() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: AssistantSettings = _session.data.consumer.assistants
	var rows: VBoxContainer = OsStyle.column(8)
	add_child(rows)
	rows.add_child(OsStyle.section("Lancer un assistant grand public"))
	if settings.min_tier > company.tier.index:
		rows.add_child(OsStyle.label("Passez au palier « %s » pour vendre votre propre assistant au public." % \
				_session.data.tiers.at(settings.min_tier).name, OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
		return
	var machines: Array[Deployment] = OsFormRows.serving_machines(company)
	if machines.is_empty():
		rows.add_child(OsStyle.label("Un assistant a besoin d'un modèle qui tourne : déployez-en un dans GPU Manager.",
				OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
		return
	if _name.is_empty():
		_name = company.store.random_name(settings)
	rows.add_child(OsFormRows.name_row(_name, 24, func(text: String) -> void: _name = text,
			func() -> String: return company.store.random_name(settings)))
	var persona_names: Array[String] = []
	for persona: AssistantPersona in settings.personas:
		persona_names.append(persona.name)
	_persona_index = clampi(_persona_index, 0, settings.personas.size() - 1)
	rows.add_child(OsFormRows.picker("Persona", "Caractère", persona_names, _persona_index, func(index: int) -> void:
		_persona_index = index
		rebuild()))
	var persona: AssistantPersona = settings.personas[_persona_index]
	rows.add_child(OsStyle.label(persona.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var ids: Array[StringName] = []
	var labels: Array[String] = []
	for skill: AssistantSkill in settings.skills:
		ids.append(skill.id)
		labels.append("%s (+%d %%)" % [skill.name, roundi(skill.appeal * 100.0)])
	rows.add_child(OsFormRows.checks("Skill", "Talents", ids, labels, _skills, func(id: StringName, on: bool) -> void:
		if on and not _skills.has(id):
			_skills.append(id)
		elif not on:
			_skills.erase(id)
		rebuild()))
	var machine_names: Array[String] = []
	for deployment: Deployment in machines:
		machine_names.append(OsFormRows.machine_label(company, deployment))
	_machine_index = clampi(_machine_index, 0, machines.size() - 1)
	rows.add_child(OsFormRows.picker("Machine", "Machine", machine_names, _machine_index, func(index: int) -> void:
		_machine_index = index
		rebuild()))
	var machine: Deployment = machines[_machine_index]
	var preview_assistant: ConsumerAssistant = ConsumerAssistant.new()
	preview_assistant.persona_id = persona.id
	preview_assistant.skills = _skills
	var quality: float = company.products.quality_on(company, machine.id)
	var fair: float = ConsumerMarket.assistant_fair_cents(settings, _session.data.products, preview_assistant, quality)
	if _price_index < 0:
		_price_index = maxi(0, settings.price_steps_cents.find(settings.default_price_cents))
	var price_names: Array[String] = []
	for price: int in settings.price_steps_cents:
		price_names.append("%s / mois" % Money.format(price))
	rows.add_child(OsFormRows.picker("Price", "Prix", price_names, _price_index, func(index: int) -> void:
		_price_index = index
		rebuild()))
	var price: int = settings.price_steps_cents[clampi(_price_index, 0, settings.price_steps_cents.size() - 1)]
	var load: float = ConsumerMarket.load_factor(settings, _skills)
	var preview: Label = OsStyle.label("Prix juste ≈ %s / mois (qualité %.0f) · charge ×%.1f par abonné · lancement %s" % [
			Money.format(roundi(fair)), quality, load, Money.format(settings.launch_cents)], OsStyle.SIZE_SMALL,
			OsStyle.SUCCESS if price <= fair else OsStyle.WARNING, true)
	preview.name = "Preview"
	rows.add_child(preview)
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	var launch: Button = OsStyle.button("Lancer l'assistant", true)
	launch.name = "Launch"
	launch.pressed.connect(func() -> void:
		var error: String = _session.launch_assistant(_name, persona.id, _skills.duplicate(), machine.id, price)
		if error.is_empty():
			message.emit("« %s » est en ligne ! Les premiers curieux arrivent ce soir." % _name, false)
			_name = ""
		else:
			message.emit(error, true))
	footer.add_child(launch)
	rows.add_child(footer)
