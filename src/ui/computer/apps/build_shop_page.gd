class_name BuildShopPage
extends OsAppPage
## Page Monte-Tout : le magasin de composants. On y compose une machine (ou le
## prototype d'un robot) pièce par pièce, on commande le kit, et il attend sur
## l'établi du garage. Le montage, c'est à la main, là-bas.

const COLOR: Color = Color(1.0, 0.82, 0.3)
const GPU_COUNTS: Array[int] = [1, 2, 4, 8]
const FORMS: Array[StringName] = [BlueprintDef.FORM_PC, BlueprintDef.FORM_SERVER]
const NOTHING_LINE: String = "L'établi est libre. Il vous juge."

var _site_id: StringName = &""
var _gpu_id: StringName = &""
var _count: int = 1
var _form: StringName = BlueprintDef.FORM_PC
## Gamme de robots dont on compose le prototype (0 : une machine).
var _line_id: int = 0
var _picks: Dictionary[StringName, StringName] = {}
## Choix faits à la main : gardés quand on change de carte graphique.
var _wanted: Dictionary[StringName, StringName] = {}
var _open_kind: StringName = &""


func refresh() -> void:
	OsStyle.clear(self)
	var workshop: Workshop = _session.company.workshop
	add_child(OsStyle.app_hero(OsApps.MONTE_TOUT, "Tous les composants, même ceux dont personne ne veut. Livraison sur l'établi, montage à la charge du client.", [
		OsStyle.stat_tile("à monter", "%d / %d" % [workshop.orders.size(), workshop.settings.max_orders], COLOR),
		OsStyle.stat_tile("montés main", str(workshop.built_total())),
	] as Array[Control]))
	add_child(OsStyle.section("Sur l'établi"))
	if workshop.orders.is_empty():
		add_child(OsStyle.label(NOTHING_LINE, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	for order: WorkOrder in workshop.orders:
		add_child(WorkOrderCard.create(_session, order, COLOR, _say))
	add_child(OsStyle.section("Composer un kit"))
	add_child(_target_row())
	var plan: BlueprintDef = _plan()
	if plan == null:
		return
	_complete_picks(plan)
	if _line_id == 0:
		add_child(_machine_row())
		add_child(_gpu_card())
	for kind: StringName in workshop.settings.kinds_of(plan):
		var shelf: ComponentShelf = ComponentShelf.create(workshop.settings, plan, kind, _picks, _gpu(), _count, kind == _open_kind, COLOR)
		shelf.toggled.connect(func(toggled: StringName) -> void:
			_open_kind = &"" if _open_kind == toggled else toggled
			refresh.call_deferred())
		shelf.chosen.connect(func(chosen_kind: StringName, id: StringName) -> void:
			_wanted[chosen_kind] = id
			refresh.call_deferred())
		add_child(shelf)
	add_child(_checkout(plan))


## Prépare la page pour le prototype d'une gamme.
func show_line(line_id: int) -> void:
	_line_id = line_id
	_wanted.clear()


# --- Choix ------------------------------------------------------------------------

func _gpu() -> GpuSpec:
	return _session.data.gpus.find(_gpu_id) if _line_id == 0 else null


func _chassis() -> RobotChassis:
	var line: RobotLine = _session.company.robots.find(_line_id)
	return _session.data.robots.find_chassis(line.chassis_id) if line != null else null


func _plan() -> BlueprintDef:
	var settings: WorkshopSettings = _session.data.workshop
	if _line_id != 0:
		var chassis: RobotChassis = _chassis()
		return settings.blueprint_for_look(chassis.look) if chassis != null else null
	if _gpu() == null:
		_gpu_id = _session.data.gpus.all()[0].id
	if not _session.company.infra.owns(_site_id) or _is_full(_site_id):
		_site_id = _first_free_site()
	if not BuildPlanner.can_use(settings, _form, _count):
		_form = BuildPlanner.default_form(_gpu(), _count)
	return settings.blueprint(_form)


## Les choix du joueur, complétés par les composants conseillés.
func _complete_picks(plan: BlueprintDef) -> void:
	var settings: WorkshopSettings = _session.data.workshop
	_picks = BuildPlanner.default_picks(settings, plan, _gpu(), _count)
	for kind: StringName in _wanted:
		var part: ComponentDef = settings.find(_wanted[kind])
		if _picks.has(kind) and part != null and part.fits_form(plan.form):
			_picks[kind] = part.id


func _target_row() -> HFlowContainer:
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var prototypes: Array[RobotLine] = []
	for line: RobotLine in _session.company.robots.lines:
		if not line.prototype and _session.company.workshop.order_for_line(line.id) == null:
			prototypes.append(line)
	var known: bool = _line_id == 0
	for line: RobotLine in prototypes:
		known = known or line.id == _line_id
	if not known:
		_line_id = 0
	var machine: Button = OsStyle.chip("Une machine", _line_id == 0, COLOR)
	machine.name = "Target_machine"
	machine.pressed.connect(func() -> void: _aim(0))
	row.add_child(machine)
	for line: RobotLine in prototypes:
		var robot: Button = OsStyle.chip("Prototype « %s »" % line.name, _line_id == line.id, COLOR)
		robot.name = "Target_%d" % line.id
		robot.pressed.connect(func() -> void: _aim(line.id))
		row.add_child(robot)
	return row


func _aim(line_id: int) -> void:
	show_line(line_id)
	refresh.call_deferred()


func _machine_row() -> HFlowContainer:
	# Les listes passent à la ligne sur un écran étroit (téléphone, casque).
	var row: HFlowContainer = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	var sites: Array[Array] = []
	for site_id: StringName in _session.company.infra.sites:
		var site: SiteDef = _session.data.infra.find_site(site_id)
		sites.append(["%s (%d / %d)" % [site.name, _session.company.site_used(site_id), site.slots], site_id])
	row.add_child(_picker("SitePicker", sites, _site_id, func(value: Variant) -> void: _site_id = value))
	var gpus: Array[Array] = []
	for gpu: GpuSpec in _session.data.gpus.all():
		var tier: int = _session.data.infra.gpu_min_tier(gpu)
		gpus.append(["%s · %.0f Go · %s%s" % [gpu.name, gpu.vram_gb, Money.format(gpu.price_eur * 100),
				" · palier %d" % tier if tier > _session.company.tier.index else ""], gpu.id])
	var gpu_picker: OptionButton = _picker("GpuPicker", gpus, _gpu_id, func(value: Variant) -> void:
		_gpu_id = value
		_form = BuildPlanner.default_form(_gpu(), _count))
	gpu_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gpu_picker)
	var counts: Array[Array] = []
	for count: int in GPU_COUNTS:
		if count <= _session.data.infra.max_gpus_per_server:
			counts.append(["× %d" % count, count])
	row.add_child(_picker("CountPicker", counts, _count, func(value: Variant) -> void:
		_count = value
		_form = BuildPlanner.default_form(_gpu(), _count)))
	var forms: Array[Array] = []
	for form: StringName in FORMS:
		if BuildPlanner.can_use(_session.data.workshop, form, _count):
			forms.append([_session.data.workshop.blueprint(form).name, form])
	row.add_child(_picker("FormPicker", forms, _form, func(value: Variant) -> void: _form = value))
	return row


func _picker(picker_name: String, entries: Array[Array], current: Variant, on_pick: Callable) -> OptionButton:
	var picker: OptionButton = OsStyle.option_button()
	picker.name = picker_name
	for i: int in entries.size():
		picker.add_item(entries[i][0])
		picker.set_item_metadata(i, entries[i][1])
		if entries[i][1] == current:
			picker.select(i)
	picker.item_selected.connect(func(index: int) -> void:
		on_pick.call(picker.get_item_metadata(index))
		refresh.call_deferred())
	return picker


func _gpu_card() -> PanelContainer:
	var gpu: GpuSpec = _gpu()
	var site: SiteDef = _session.data.infra.find_site(_site_id)
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	var line: HBoxContainer = OsStyle.row(16)
	card.add_child(line)
	line.add_child(ComponentShelf.icon(_session.data.workshop.gpu_model(gpu), 120.0))
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(rows)
	var title: Label = OsStyle.label("%d × %s" % [_count, gpu.name], OsStyle.SIZE_TITLE, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(title)
	var watts: float = Deployment.BASE_POWER_WATTS + gpu.power_watts * _count
	var power: int = roundi(watts * 24.0 / 1000.0 * _session.data.economy.electricity_eur_per_kwh * 100.0 * (site.pue if site != null else 1.0))
	var specs: HFlowContainer = HFlowContainer.new()
	specs.add_theme_constant_override("h_separation", 6)
	specs.add_theme_constant_override("v_separation", 6)
	for text: String in ["%.0f Go de VRAM" % (gpu.vram_gb * _count), "%.0f Go/s" % gpu.bandwidth_gbps, "%s d'électricité / jour" % Money.format(power)]:
		specs.add_child(UiKit.pill(text, COLOR, OsStyle.SIZE_TINY))
	rows.add_child(specs)
	if not gpu.flavor_text.is_empty():
		rows.add_child(OsStyle.label(gpu.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return card


# --- Commande ----------------------------------------------------------------------

func _checkout(plan: BlueprintDef) -> PanelContainer:
	var company: Company = _session.company
	var settings: WorkshopSettings = _session.data.workshop
	var gpu: GpuSpec = _gpu()
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Checkout"
	var rows: VBoxContainer = OsStyle.column(8)
	card.add_child(rows)
	var problem: String = BuildPlanner.problem(settings, plan, gpu, _count, _picks)
	if problem.is_empty() and _line_id == 0:
		problem = company.server_refusal(_site_id, _gpu_id, _count)
	var risk: float = BuildPlanner.fail_factor(settings, _picks)
	var facts: PackedStringArray = ["risque de panne × %.2f" % risk]
	if gpu != null:
		facts.append("%.0f W en pointe" % BuildPlanner.watts(settings, gpu, _count, _picks))
	rows.add_child(OsStyle.label(" · ".join(facts), OsStyle.SIZE_SMALL, OsStyle.SUCCESS if risk <= 1.0 else OsStyle.WARNING))
	if not problem.is_empty():
		rows.add_child(OsStyle.label(problem, OsStyle.SIZE_SMALL, OsStyle.DANGER, true))
	var footer: HBoxContainer = OsStyle.row(10)
	rows.add_child(footer)
	var price: int = WorkshopDesk.prototype_price_cents(company, _chassis(), _picks) if gpu == null \
			else WorkshopDesk.machine_price_cents(company, gpu, _count, _picks, _session.time.clock.day())
	var amount: Label = OsStyle.label(Money.format(price), OsStyle.SIZE_TITLE + 4, OsStyle.WARNING)
	amount.add_theme_font_override("font", UiKit.FONT_BLACK)
	footer.add_child(amount)
	footer.add_child(OsStyle.spacer())
	if gpu != null:
		footer.add_child(_delegate_button(company, gpu, problem))
	var order: Button = OsStyle.button("Commander les pièces", true, COLOR)
	order.name = "Order"
	order.disabled = not problem.is_empty() or company.workshop.is_full()
	order.pressed.connect(_order)
	footer.add_child(order)
	if company.workshop.is_full():
		rows.add_child(OsStyle.label("L'établi déborde. Finissez un montage avant d'en commander un autre.", OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	return card


func _delegate_button(company: Company, gpu: GpuSpec, problem: String) -> Button:
	var workshop: Workshop = company.workshop
	var form: StringName = BuildPlanner.default_form(gpu, _count)
	var allowed: bool = workshop.can_delegate(form) or company.sandbox
	var button: Button = OsStyle.button("Le stagiaire s'en charge (+%s)" % Money.format(workshop.settings.delegate_fee_cents) if allowed
			else "Stagiaire : attend un exemple")
	button.name = "Delegate"
	button.tooltip_text = "Pièces standard, montage immédiat, un peu plus de pannes. Il lui faut d'abord un « %s » monté par vous pour copier." % workshop.settings.blueprint(form).name
	button.disabled = not allowed or not problem.is_empty()
	button.pressed.connect(func() -> void:
		var error: String = _session.delegate_server(_site_id, _gpu_id, _count)
		_say(error if not error.is_empty() else workshop.settings.line(&"delegate", workshop.rng), not error.is_empty()))
	return button


func _order() -> void:
	var error: String = _session.order_prototype(_line_id, _picks) if _line_id != 0 \
			else _session.order_machine(_site_id, _gpu_id, _count, _form, _picks)
	_say(error if not error.is_empty() else "Les pièces vous attendent sur l'établi du garage. Le tournevis aussi.", not error.is_empty())


func _say(text: String, is_error: bool) -> void:
	message.emit(text, is_error)


func _is_full(site_id: StringName) -> bool:
	var site: SiteDef = _session.data.infra.find_site(site_id)
	return site == null or _session.company.site_used(site_id) >= site.slots


## Le premier lieu qui a encore de la place, sinon le premier tout court.
func _first_free_site() -> StringName:
	for site_id: StringName in _session.company.infra.sites:
		if not _is_full(site_id):
			return site_id
	return _session.company.infra.sites[0]
