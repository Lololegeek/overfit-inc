class_name RobotDesignForm
extends PanelContainer
## Formulaire « Concevoir un robot » de l'atelier : un nom, un corps, un métier
## et un cerveau. L'aperçu dit ce qu'un robot rapportera par jour avant de se
## lancer. Les choix survivent aux rafraîchissements de la page.

signal message(text: String, is_error: bool)

const COLOR: Color = Color(0.98, 0.7, 0.28)

var _session: GameSession
var _name: String = ""
var _chassis_id: StringName = &""
var _job_id: StringName = &""
var _brain_index: int = 0
var _preview: ModelPreview


func bind(session: GameSession) -> void:
	_session = session
	add_theme_stylebox_override("panel", OsStyle.panel(Color(COLOR, 0.06), Color(COLOR, 0.25), 14))
	name = "DesignForm"


func rebuild() -> void:
	if _preview == null:
		_preview = ModelPreview.create()
	if _preview.get_parent() != null:
		_preview.get_parent().remove_child(_preview)
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: RobotSettings = _session.data.robots
	if _name.is_empty():
		_name = company.robots.random_name(settings)
	var unlocked: Array[RobotChassis] = []
	for body: RobotChassis in settings.chassis:
		if body.min_tier <= company.tier.index:
			unlocked.append(body)
	if settings.find_chassis(_chassis_id) == null or not unlocked.has(settings.find_chassis(_chassis_id)):
		_chassis_id = unlocked[0].id if not unlocked.is_empty() else &""
	var chassis: RobotChassis = settings.find_chassis(_chassis_id)
	if chassis != null:
		var body: Node3D = RobotModel.build(chassis.look, chassis.color)
		if chassis.look == &"drone":
			body.position.y = 0.45
		_preview.show_model(String(chassis.id), body, RobotModel.height(chassis.look))
	var layout: HBoxContainer = OsStyle.row(18)
	add_child(layout)
	layout.add_child(_preview)
	var rows: VBoxContainer = OsStyle.column(8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(rows)
	rows.add_child(OsStyle.section("Concevoir un robot"))
	if chassis == null:
		rows.add_child(OsStyle.label("Aucun corps de robot disponible.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
		return
	if not chassis.jobs.has(_job_id):
		_job_id = chassis.jobs[0]
	rows.add_child(_name_row())
	var chassis_names: Array[String] = []
	for body: RobotChassis in unlocked:
		chassis_names.append("%s · %s · puce %.0f Go" % [body.name, Money.format(RobotYield.price_cents(company, body)), body.memory_gb])
	rows.add_child(_picker("Chassis", "Corps", chassis_names, unlocked.find(chassis), func(index: int) -> void:
		_chassis_id = unlocked[index].id
		_brain_index = 0
		rebuild()))
	rows.add_child(OsStyle.label(chassis.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var job_names: Array[String] = []
	for job_id: StringName in chassis.jobs:
		var job: RobotJob = settings.find_job(job_id)
		job_names.append("%s · jusqu'à %s/jour · qualité %.0f+" % [job.name, Money.format(job.pay_cents), job.min_quality])
	rows.add_child(_picker("Job", "Métier", job_names, chassis.jobs.find(_job_id), func(index: int) -> void:
		_job_id = chassis.jobs[index]
		rebuild()))
	var brains: Array[RobotBrainChoice] = RobotBrainChoice.for_chassis(company, chassis)
	if brains.is_empty():
		rows.add_child(OsStyle.label("Aucun modèle ne tient dans cette puce.", OsStyle.SIZE_SMALL, OsStyle.DANGER))
		return
	_brain_index = clampi(_brain_index, 0, brains.size() - 1)
	var brain_names: Array[String] = []
	for choice: RobotBrainChoice in brains:
		brain_names.append(choice.label())
	rows.add_child(_picker("Brain", "Cerveau", brain_names, _brain_index, func(index: int) -> void:
		_brain_index = index
		rebuild()))
	var brain: RobotBrainChoice = brains[_brain_index]
	var job: RobotJob = settings.find_job(_job_id)
	var success: float = RobotYield.success(company, job, brain.quality)
	var rookie: RobotRank = settings.ranks[0]
	var per_day: int = RobotYield.net_cents(company, job, brain.quality, rookie)
	var room: int = maxi(0, RobotYield.market(company, job) - company.robots.units_on_job(job.id))
	var preview: Label = OsStyle.label("Réussite estimée %d %% · %s par robot et par jour · remboursé en %d jours · %d places à prendre · fabriqué en %d j" % [
			roundi(success * 100.0), Money.format(per_day), RobotYield.payback_days(company, chassis, job, brain.quality, rookie),
			room, chassis.build_days], OsStyle.SIZE_SMALL,
			OsStyle.SUCCESS if success >= 0.6 and room > 0 else OsStyle.WARNING, true)
	preview.name = "Preview"
	rows.add_child(preview)
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	var create: Button = OsStyle.button("Créer la gamme", true)
	create.name = "Create"
	create.pressed.connect(func() -> void:
		var error: String = _session.design_robot(_name, _chassis_id, _job_id, brain.model.id, brain.quant.id)
		if error.is_empty():
			message.emit("« %s » est prêt sur plan. Lancez la fabrication !" % _name, false)
			_name = ""
		else:
			message.emit(error, true))
	footer.add_child(create)
	rows.add_child(footer)


func _name_row() -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(_caption("Nom"))
	var field: LineEdit = LineEdit.new()
	field.name = "Name"
	field.text = _name
	field.max_length = 28
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", OsStyle.SIZE_SMALL)
	field.text_changed.connect(func(text: String) -> void: _name = text)
	line.add_child(field)
	var dice: Button = OsStyle.button("Au hasard")
	dice.name = "RandomName"
	dice.pressed.connect(func() -> void:
		_name = _session.company.robots.random_name(_session.data.robots)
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
	picker.item_selected.connect(func(index: int) -> void: on_pick.call_deferred(index))
	line.add_child(picker)
	return line


static func _caption(text: String) -> Label:
	var title: Label = OsStyle.label(text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED)
	title.custom_minimum_size.x = 80
	return title


func _exit_tree() -> void:
	if _preview != null and _preview.get_parent() == null:
		_preview.free()
