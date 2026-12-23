class_name OsFormRows
extends RefCounted
## Lignes de formulaire partagées par les applis de conception (nom avec dé,
## liste déroulante, cases à cocher) : une légende à gauche, le champ à droite.

const CAPTION_WIDTH: float = 110.0


static func caption(text: String) -> Label:
	var title: Label = OsStyle.label(text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED)
	title.custom_minimum_size.x = CAPTION_WIDTH
	return title


## Champ « Nom » et son bouton « Au hasard » (`random_name` renvoie un nom).
static func name_row(text: String, max_length: int, on_change: Callable, random_name: Callable) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(caption("Nom"))
	var field: LineEdit = LineEdit.new()
	field.name = "Name"
	field.text = text
	field.max_length = max_length
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", OsStyle.SIZE_SMALL)
	field.text_changed.connect(func(value: String) -> void: on_change.call(value))
	line.add_child(field)
	var dice: Button = OsStyle.button("Au hasard")
	dice.name = "RandomName"
	dice.pressed.connect(func() -> void:
		var value: String = random_name.call()
		field.text = value
		on_change.call(value))
	line.add_child(dice)
	return line


static func picker(node_name: String, title: String, items: Array[String], selected: int, on_pick: Callable) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(caption(title))
	var options: OptionButton = OsStyle.option_button()
	options.name = node_name
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.clip_text = true
	for item: String in items:
		options.add_item(item)
	if not items.is_empty():
		options.select(clampi(selected, 0, items.size() - 1))
	options.item_selected.connect(func(index: int) -> void: on_pick.call_deferred(index))
	line.add_child(options)
	return line


## Pastilles à cocher : `ids` et `labels` vont par paires ; `on_toggle(id, on)`.
static func checks(prefix: String, title: String, ids: Array[StringName], labels: Array[String],
		selected: Array[StringName], on_toggle: Callable, color: Color = OsStyle.ACCENT) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row(6)
	line.add_child(caption(title))
	var flow: HFlowContainer = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for i: int in ids.size():
		var id: StringName = ids[i]
		var box: Button = OsStyle.chip(labels[i], selected.has(id), color)
		box.name = "%s_%s" % [prefix, id]
		box.toggled.connect(func(on: bool) -> void: on_toggle.call_deferred(id, on))
		flow.add_child(box)
	line.add_child(flow)
	return line


static func serving_machines(company: Company) -> Array[Deployment]:
	var machines: Array[Deployment] = []
	for deployment: Deployment in company.deployments():
		if deployment.is_serving():
			machines.append(deployment)
	return machines


static func machine_label(company: Company, deployment: Deployment) -> String:
	var model: ModelSpec = company.find_model(deployment.model_id)
	return "%s · %s · %d requête(s)" % [deployment.name, model.name if model != null else "?", company.concurrent_on(deployment.id)]
