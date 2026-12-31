class_name RobotsPage
extends OsAppPage
## Page RoboFab : l'atelier où l'on conçoit des robots qui tournent avec l'IA
## (un corps, un métier, un cerveau tiré d'un modèle), où on les fabrique et
## d'où on suit ce qu'ils rapportent (et ce qu'ils cassent).

const COLOR: Color = Color(0.98, 0.7, 0.28)

var _form: RobotDesignForm


func refresh() -> void:
	if _form != null and _form.get_parent() == self:
		remove_child(_form)
	OsStyle.clear(self)
	var robots: Robots = _session.company.robots
	var tiles: Array[Control] = [
		OsStyle.stat_tile("au travail", str(robots.units_total()), COLOR),
		OsStyle.stat_tile("en fabrication", str(robots.building_total()), OsStyle.TEXT),
		OsStyle.stat_tile("recette d'hier", Money.format(robots.daily_revenue_cents()), OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.ROBOFAB, "Des robots qui tournent avec vos modèles. Plus le cerveau est bon, moins ils font de bêtises. En théorie.", tiles))
	if _form == null:
		_form = RobotDesignForm.new()
		_form.bind(_session)
		_form.message.connect(func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	add_child(_form)
	_form.rebuild()
	_add_fleet(robots)
	_add_agencies(robots)
	add_child(OsStyle.section("Vos gammes (%d / %d)" % [robots.lines.size(), _session.data.robots.max_lines]))
	if robots.lines.is_empty():
		add_child(OsStyle.label("Aucun robot pour l'instant. Le garage est calme. Trop calme.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	for line: RobotLine in robots.lines:
		add_child(RobotLineCard.create(_session, line, func(text: String, is_error: bool) -> void: message.emit(text, is_error)))


## Commandes de flotte : offres à prendre et commandes en cours.
func _add_fleet(robots: Robots) -> void:
	if robots.lines.is_empty():
		return
	var fleet: FleetOrders = robots.fleet
	add_child(OsStyle.section("Commandes de flotte (%d en cours)" % fleet.active().size()))
	if fleet.orders.is_empty():
		var hint: String = "Les grandes entreprises louent des robots par dizaines, payés au-dessus du marché, avec une prime à la fin."
		if fleet.next_offer_day >= 0:
			hint += " Prochaine offre vers le jour %d." % (fleet.next_offer_day + 1)
		add_child(OsStyle.label(hint, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	for order: FleetOrder in fleet.offers() + fleet.active():
		add_child(FleetOrderCard.create(_session, order, func(text: String, is_error: bool) -> void: message.emit(text, is_error)))


## Agences dans d'autres villes : plus de clients, chacune avec son caractère.
func _add_agencies(robots: Robots) -> void:
	var company: Company = _session.company
	if not CompanyLevel.has(company, RobotAgencies.FEATURE) and robots.agencies.open.is_empty():
		return
	var settings: RobotSettings = _session.data.robots
	add_child(OsStyle.section("Agences (%d / %d ouvertes)" % [robots.agencies.open.size(), settings.max_agencies]))
	add_child(OsStyle.label("Chaque ville change les règles pour tout l'atelier. Vous n'en gardez que %d à la fois : choisissez votre style." % settings.max_agencies,
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var gallery: HFlowContainer = HFlowContainer.new()
	gallery.name = "Agencies"
	gallery.add_theme_constant_override("h_separation", 12)
	gallery.add_theme_constant_override("v_separation", 12)
	for agency: AgencyDef in settings.agencies:
		gallery.add_child(AgencyCard.create(_session, agency, func(text: String, is_error: bool) -> void: message.emit(text, is_error)))
	add_child(gallery)


func _exit_tree() -> void:
	if _form != null and _form.get_parent() == null:
		_form.free()
