class_name ComponentShelf
extends VBoxContainer
## Rayon d'une famille de composants dans Monte-Tout : replié, on voit le
## choix du moment ; déplié, toutes les références avec leur photo, leur prix,
## leur fiabilité et ce qui les empêche d'aller avec le reste.

signal toggled(kind: StringName)
signal chosen(kind: StringName, component_id: StringName)

const TITLES: Dictionary[StringName, String] = {
	&"case": "Boîtier", &"motherboard": "Carte mère", &"cpu": "Processeur", &"paste": "Pâte thermique",
	&"cooler": "Refroidissement", &"ram": "Mémoire", &"nvme": "Stockage", &"psu": "Alimentation",
	&"fan": "Ventilateurs", &"battery": "Batterie", &"brain": "Module cerveau", &"fasteners": "Visserie",
}
const ICON: String = "res://assets/images/parts/%s.png"
const FASTENER_ICON: String = "screw"
const CARD_WIDTH: float = 208.0


static func create(settings: WorkshopSettings, plan: BlueprintDef, kind: StringName, picks: Dictionary[StringName, StringName],
		gpu: GpuSpec, count: int, open: bool, color: Color) -> ComponentShelf:
	var shelf: ComponentShelf = ComponentShelf.new()
	shelf.name = "Shelf_%s" % kind
	shelf.add_theme_constant_override("separation", 6)
	shelf.add_child(shelf._header(settings.find(picks[kind]), kind, open, color))
	if open:
		var grid: HFlowContainer = HFlowContainer.new()
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		for part: ComponentDef in settings.parts_for(plan.form, kind):
			grid.add_child(shelf._card(part, picks[kind] == part.id, BuildPlanner.problem_with(settings, part, gpu, count, picks), color))
		shelf.add_child(grid)
	return shelf


static func icon(model: String, side: float) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	var path: String = ICON % (model.get_file() if not model.is_empty() else FASTENER_ICON)
	if ResourceLoader.exists(path):
		picture.texture = load(path) as Texture2D
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(side, side)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


static func price_text(part: ComponentDef) -> String:
	return "inclus" if part.price_cents == 0 else (Money.format_signed(part.price_cents) if part.price_cents < 0 or part.form == BlueprintDef.FORM_ROBOT else Money.format(part.price_cents))


func _header(part: ComponentDef, kind: StringName, open: bool, color: Color) -> Button:
	var button: Button = OsStyle.button("", false, color)
	button.name = "Open_%s" % kind
	button.custom_minimum_size.y = 54.0
	button.pressed.connect(func() -> void: toggled.emit(kind))
	var row: HBoxContainer = OsStyle.row(12)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	row.add_child(icon(part.model, 38.0))
	var title: Label = OsStyle.label(TITLES.get(kind, String(kind)), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED)
	title.custom_minimum_size.x = 128.0
	row.add_child(title)
	var part_name: Label = OsStyle.label(part.name, OsStyle.SIZE_BODY, OsStyle.TEXT)
	part_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	part_name.clip_text = true
	row.add_child(part_name)
	row.add_child(OsStyle.label(price_text(part), OsStyle.SIZE_BODY, OsStyle.WARNING))
	row.add_child(OsStyle.label("▲" if open else "▼", OsStyle.SIZE_TINY, OsStyle.TEXT_FAINT))
	return button


func _card(part: ComponentDef, selected: bool, problem: String, color: Color) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(color) if selected else OsStyle.card()
	card.name = "Part_%s" % part.id
	card.custom_minimum_size.x = CARD_WIDTH
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var picture: TextureRect = icon(part.model, 104.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rows.add_child(picture)
	var title: Label = OsStyle.label(part.name, OsStyle.SIZE_SMALL, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(title)
	var specs: PackedStringArray = []
	for text: String in [part.socket, part.ram, "%.0f W" % part.power if part.power > 0.0 else ""]:
		if not text.is_empty():
			specs.append(text)
	specs.append("fiabilité %d/5" % part.stars())
	rows.add_child(OsStyle.label(" · ".join(specs), OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED, true))
	var note: Label = OsStyle.label(part.flavor_text, OsStyle.SIZE_TINY, OsStyle.TEXT_FAINT, true)
	note.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.add_child(note)
	if not problem.is_empty():
		rows.add_child(OsStyle.label(problem, OsStyle.SIZE_TINY, OsStyle.DANGER, true))
	var footer: HBoxContainer = OsStyle.row(6)
	footer.add_child(OsStyle.label(price_text(part), OsStyle.SIZE_BODY, OsStyle.WARNING))
	footer.add_child(OsStyle.spacer())
	var pick: Button = OsStyle.button("Choisi" if selected else "Prendre", selected, color)
	pick.name = "Pick_%s" % part.id
	pick.disabled = selected
	pick.pressed.connect(func() -> void: chosen.emit(part.kind, part.id))
	footer.add_child(pick)
	rows.add_child(footer)
	return card
