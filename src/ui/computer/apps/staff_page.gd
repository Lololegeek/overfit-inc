class_name StaffPage
extends OsAppPage
## Page LinkedOut : l'équipe en place (salaires, effets, licenciement) et les
## candidats de la semaine, chacun avec son métier et son petit défaut.

const COLOR: Color = Color(0.36, 0.62, 1.0)


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: StaffSettings = _session.data.staff
	var effects: StaffEffects = company.staff_effects()
	var tiles: Array[Control] = [
		OsStyle.stat_tile("équipe", "%d / %d" % [company.staff.size(), settings.max_staff], COLOR),
		OsStyle.stat_tile("salaires / jour", Money.format(company.staff.payroll_cents()), OsStyle.WARNING),
		OsStyle.stat_tile("pannes", "%+.0f %%" % ((effects.outage_factor() - 1.0) * 100.0), OsStyle.SUCCESS),
	]
	if settings.morale != null and not company.staff.employees.is_empty():
		tiles.append(OsStyle.stat_tile("moral", "%d / 100" % roundi(company.staff.morale.value),
				MoraleCard.mood_color(company.staff.morale, settings.morale)))
	add_child(OsStyle.hero("LinkedOut", "Le réseau professionnel où tout le monde est « passionné par l'IA générative ».", COLOR, tiles))
	add_child(OsStyle.section("Mon équipe"))
	if company.staff.employees.is_empty():
		add_child(OsStyle.label("Personne pour l'instant. Vous faites tout, même le café, même le support, même pleurer.",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	else:
		add_child(OsStyle.label("Effet total : %s" % StaffEffects.describe(effects.totals), OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	var morale_card: PanelContainer = MoraleCard.build(_session, func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	if morale_card != null:
		add_child(morale_card)
	for employee: Employee in company.staff.employees:
		add_child(_employee_card(employee, true))
	add_child(OsStyle.section("Candidats de la semaine"))
	if company.staff.candidates.is_empty():
		add_child(OsStyle.label("Aucun CV cette semaine. Les nouveaux arrivent tous les %d jours." % settings.refresh_days,
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	for candidate: Employee in company.staff.candidates:
		add_child(_employee_card(candidate, false))


func _employee_card(employee: Employee, hired: bool) -> PanelContainer:
	var settings: StaffSettings = _session.data.staff
	var role: StaffRole = settings.find_role(employee.role_id)
	var quirk: StaffQuirk = settings.find_quirk(employee.quirk_id)
	var card: PanelContainer = OsStyle.card() if hired else OsStyle.accent_card(COLOR)
	card.name = "%s_%d" % ["Employee" if hired else "Candidate", employee.id]
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(employee.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label(role.name if role != null else String(employee.role_id), OsStyle.SIZE_SMALL, COLOR))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("%s / jour" % Money.format(employee.salary_cents), OsStyle.SIZE_SMALL, OsStyle.WARNING))
	rows.add_child(header)
	if quirk != null:
		rows.add_child(OsStyle.label("Trait : %s" % quirk.name, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	if role != null:
		if not hired:
			rows.add_child(OsStyle.label(role.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
		var productivity: float = quirk.productivity if quirk != null else 1.0
		var summary: String = StaffEffects.describe(role.effects, productivity)
		if quirk != null and not quirk.effects.is_empty():
			summary += " · " + StaffEffects.describe(quirk.effects)
		rows.add_child(OsStyle.label(summary, OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.spacer())
	if hired:
		var severance: int = employee.salary_cents * settings.severance_days
		var fire: Button = OsStyle.button("Licencier (%s)" % Money.format(severance))
		fire.name = "Fire_%d" % employee.id
		fire.pressed.connect(func() -> void:
			var error: String = _session.fire(employee.id)
			message.emit(error if not error.is_empty() else "%s quitte l'entreprise avec l'agrafeuse et un post LinkedOut très inspirant." % employee.name,
					not error.is_empty()))
		footer.add_child(fire)
	else:
		var locked: bool = role != null and role.min_tier > _session.company.tier.index
		var hire: Button = OsStyle.button("Palier %d requis" % (role.min_tier + 1) if locked else "Embaucher", not locked)
		hire.name = "Hire_%d" % employee.id
		hire.disabled = locked
		hire.pressed.connect(func() -> void:
			var error: String = _session.hire(employee.id)
			message.emit(error if not error.is_empty() else "%s rejoint l'équipe. Premier réflexe : changer son titre en « Founding Engineer »." % employee.name,
					not error.is_empty()))
		footer.add_child(hire)
	rows.add_child(footer)
	return card
