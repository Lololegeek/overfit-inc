class_name GadgetDesignForm
extends PanelContainer
## Formulaire « Concevoir un gadget » de Bidule : un nom, une forme, des
## options, l'assistant qui vit dedans et un prix de vente. L'aperçu donne le
## coût d'une pièce, le prix juste et la marge.

signal message(text: String, is_error: bool)

const COLOR: Color = Color(0.48, 0.66, 1.0)

var _session: GameSession
var _name: String = ""
var _form_index: int = 0
var _options: Array[StringName] = [&"oled"]
var _assistant_index: int = 0
var _price_index: int = 3
var _preview: ModelPreview


func bind(session: GameSession) -> void:
	_session = session
	name = "DesignForm"
	add_theme_stylebox_override("panel", OsStyle.panel(Color(COLOR, 0.06), Color(COLOR, 0.25), 14))


func rebuild() -> void:
	if _preview == null:
		_preview = ModelPreview.create()
	if _preview.get_parent() != null:
		_preview.get_parent().remove_child(_preview)
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: GadgetSettings = _session.data.consumer.gadgets
	var layout: HBoxContainer = OsStyle.row(18)
	add_child(layout)
	layout.add_child(_preview)
	var rows: VBoxContainer = OsStyle.column(8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(rows)
	rows.add_child(OsStyle.section("Concevoir un gadget IA"))
	if settings.min_tier > company.tier.index:
		rows.add_child(OsStyle.label("Passez au palier « %s » pour fabriquer du matériel." % \
				_session.data.tiers.at(settings.min_tier).name, OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
		return
	if company.store.assistants.is_empty():
		rows.add_child(OsStyle.label("Un gadget a besoin d'un assistant qui vive dedans : lancez-en un dans Persona.",
				OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
		return
	if _name.is_empty():
		_name = _random_name()
	rows.add_child(OsFormRows.name_row(_name, 24, func(text: String) -> void: _name = text, _random_name))
	var forms: Array[GadgetForm] = []
	for form: GadgetForm in settings.forms:
		if form.min_tier <= company.tier.index:
			forms.append(form)
	_form_index = clampi(_form_index, 0, forms.size() - 1)
	var form_names: Array[String] = []
	for form: GadgetForm in forms:
		form_names.append("%s · ~%s" % [form.name, Money.format(form.reference_price_cents)])
	rows.add_child(OsFormRows.picker("Form", "Forme", form_names, _form_index, func(index: int) -> void:
		_form_index = index
		rebuild()))
	var form: GadgetForm = forms[_form_index]
	_preview.show_model("%s:%s" % [form.id, ",".join(_options)], GadgetModel.build(form.look, form.color, _options),
			GadgetModel.height(form.look) * 1.3)
	rows.add_child(OsStyle.label(form.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var ids: Array[StringName] = []
	var labels: Array[String] = []
	for option: GadgetOption in settings.options:
		ids.append(option.id)
		labels.append("%s (+%s)" % [option.name, Money.format(option.cost_cents)])
	rows.add_child(OsFormRows.checks("Option", "Options", ids, labels, _options, func(id: StringName, on: bool) -> void:
		if on and not _options.has(id):
			_options.append(id)
		elif not on:
			_options.erase(id)
		rebuild(), COLOR))
	var assistants: Array[ConsumerAssistant] = company.store.assistants
	_assistant_index = clampi(_assistant_index, 0, assistants.size() - 1)
	var assistant_names: Array[String] = []
	for assistant: ConsumerAssistant in assistants:
		assistant_names.append("%s · %d abonnés" % [assistant.name, roundi(assistant.users)])
	rows.add_child(OsFormRows.picker("Assistant", "Assistant", assistant_names, _assistant_index, func(index: int) -> void:
		_assistant_index = index
		rebuild()))
	var assistant: ConsumerAssistant = assistants[_assistant_index]
	var steps: Array[int] = GadgetDesk.price_steps_cents(settings, form.id, _options)
	_price_index = clampi(_price_index, 0, steps.size() - 1)
	var price_names: Array[String] = []
	for price: int in steps:
		price_names.append(Money.format(price))
	rows.add_child(OsFormRows.picker("Price", "Prix", price_names, _price_index, func(index: int) -> void:
		_price_index = index
		rebuild()))
	var price: int = steps[_price_index]
	var unit: int = ConsumerMarket.unit_cost_cents(settings, form.id, _options)
	var preview_gadget: Gadget = Gadget.new()
	preview_gadget.form_id = form.id
	preview_gadget.options = _options
	var quality: float = company.products.quality_on(company, assistant.deployment_id)
	var fair: float = ConsumerMarket.gadget_fair_cents(settings, _session.data.products, preview_gadget, quality)
	var preview: Label = OsStyle.label("Coût %s pièce · prix juste ≈ %s · marge %s · prototype %s · %d j d'usine" % [
			Money.format(unit), Money.format(roundi(fair)), Money.format(price - unit), Money.format(settings.design_cents),
			settings.lead_days], OsStyle.SIZE_SMALL, OsStyle.SUCCESS if price > unit and price <= fair else OsStyle.WARNING, true)
	preview.name = "Preview"
	rows.add_child(preview)
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	var create: Button = OsStyle.button("Créer le prototype", true)
	create.name = "Create"
	create.pressed.connect(func() -> void:
		var error: String = _session.design_gadget(_name, form.id, _options.duplicate(), assistant.id, price)
		if error.is_empty():
			message.emit("Prototype « %s » validé ! Commandez un premier lot à l'usine." % _name, false)
			_name = ""
		else:
			message.emit(error, true))
	footer.add_child(create)
	rows.add_child(footer)


func _random_name() -> String:
	return _session.company.store.random_gadget_name(_session.data.consumer.gadgets)


func _exit_tree() -> void:
	if _preview != null and _preview.get_parent() == null:
		_preview.free()
