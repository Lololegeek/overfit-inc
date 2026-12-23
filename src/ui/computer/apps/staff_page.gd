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
	add_child(OsStyle.app_hero(OsApps.LINKEDOUT, "Le réseau professionnel où tout le monde est « passionné par l'IA générative ».", tiles))
	add_child(OsStyle.section("Mon équipe"))
	if company.staff.employees.is_empty():
		add_child(OsStyle.label("Personne pour l'instant. Vous faites tout, même le café, même le support, même pleurer.",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	else:
		add_child(OsStyle.label("Effet total : %s" % StaffEffects.describe(effects.totals), OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
	var morale_card: PanelContainer = MoraleCard.build(_session, func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	if morale_card != null:
		add_child(morale_card)
	add_child(_grid(company.staff.employees, true))
	add_child(OsStyle.section("Candidats de la semaine"))
	if company.staff.candidates.is_empty():
		add_child(OsStyle.label("Aucun CV cette semaine. Les nouveaux arrivent tous les %d jours." % settings.refresh_days,
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	add_child(_grid(company.staff.candidates, false))


## Les fiches en grille : elles passent à la ligne selon la largeur.
func _grid(people: Array[Employee], hired: bool) -> HFlowContainer:
	var flow: HFlowContainer = HFlowContainer.new()
	flow.name = "Team" if hired else "Candidates"
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	for person: Employee in people:
		flow.add_child(_employee_card(person, hired))
	return flow


func _employee_card(employee: Employee, hired: bool) -> PanelContainer:
	var settings: StaffSettings = _session.data.staff
	var role: StaffRole = settings.find_role(employee.role_id)
	var quirk: StaffQuirk = settings.find_quirk(employee.quirk_id)
	var card: PanelContainer = PanelContainer.new()
	card.name = "%s_%d" % ["Employee" if hired else "Candidate", employee.id]
	card.custom_minimum_size = Vector2(320, 0)
	card.clip_contents = true
	var face_color: Color = OsAvatar.tint_of(employee.name)
	var box: StyleBoxFlat = OsStyle.panel(Color(0.08, 0.075, 0.15, 0.95), Color(face_color, 0.35), 0)
	box.set_corner_radius_all(16)
	card.add_theme_stylebox_override("panel", box)
	var stack: VBoxContainer = OsStyle.column(0)
	card.add_child(stack)
	# Bandeau de profil en dégradé, l'avatar à cheval dessus.
	var banner: ColorRect = ColorRect.new()
	banner.custom_minimum_size = Vector2(0, 46)
	banner.color = Color(face_color.darkened(0.35), 0.85)
	stack.add_child(banner)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	margin.add_theme_constant_override("margin_top", -30)
	stack.add_child(margin)
	var rows: VBoxContainer = OsStyle.column(6)
	margin.add_child(rows)
	var top: HBoxContainer = OsStyle.row(10)
	top.add_child(OsAvatar.create(employee.name, 64, face_color))
	top.add_child(OsStyle.spacer())
	var salary: VBoxContainer = OsStyle.column(0)
	salary.alignment = BoxContainer.ALIGNMENT_END
	var pay: Label = OsStyle.label(Money.format(employee.salary_cents), OsStyle.SIZE_TITLE, OsStyle.WARNING)
	pay.add_theme_font_override("font", UiKit.FONT_BLACK)
	pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	salary.add_child(pay)
	var per_day: Label = OsStyle.label("par jour", OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED)
	per_day.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	salary.add_child(per_day)
	top.add_child(salary)
	rows.add_child(top)
	var person: Label = OsStyle.label(employee.name, OsStyle.SIZE_TITLE, OsStyle.TEXT, true)
	person.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(person)
	var role_pill: PanelContainer = UiKit.pill(role.name if role != null else String(employee.role_id), COLOR, OsStyle.SIZE_TINY + 1)
	role_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rows.add_child(role_pill)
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
