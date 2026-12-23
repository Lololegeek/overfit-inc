class_name Staff
extends RefCounted
## L'équipe d'Overfit Inc. : les employés, les candidats de la semaine, les
## salaires et les anecdotes. Tirages séparés du reste de la partie.

const RNG_SALT: int = 0x5AFF

var employees: Array[Employee] = []
var candidates: Array[Employee] = []
var next_id: int = 1
## Jour où les candidats ont été renouvelés (-1 : jamais).
var refreshed_day: int = -1
var rng: RngService
## Moral de l'équipe (de 0 à 100).
var morale: TeamMorale = TeamMorale.new()


static func create(seed_value: int) -> Staff:
	var staff: Staff = Staff.new()
	staff.rng = RngService.new(seed_value ^ RNG_SALT)
	return staff


func size() -> int:
	return employees.size()


func payroll_cents() -> int:
	var total: int = 0
	for employee: Employee in employees:
		total += employee.salary_cents
	return total


func effects(settings: StaffSettings) -> StaffEffects:
	return StaffEffects.of(employees, settings, productivity(settings))


## Multiplicateur de rendement dû au moral (1 sans réglages de moral).
func productivity(settings: StaffSettings) -> float:
	return morale.productivity(settings.morale) if settings.morale != null else 1.0


## Coût d'une fête pour toute l'équipe, en centimes.
func party_cost_cents(settings: StaffSettings, cash_scale: float = 1.0) -> int:
	if settings.morale == null:
		return 0
	return morale.party_cost_cents(settings.morale, employees.size(), cash_scale)


## Organise une fête d'équipe : coûte de l'argent, remonte le moral.
func throw_party(settings: StaffSettings, ledger: Ledger, day: int, tick: int, cash_scale: float = 1.0,
		free: bool = false) -> String:
	if settings.morale == null:
		return "Ici, on ne fait pas la fête. On fait des epochs."
	var blocker: String = morale.party_blocker(settings.morale, employees.size(), day)
	if not blocker.is_empty():
		return blocker
	var cost: int = party_cost_cents(settings, cash_scale)
	if not free and not ledger.can_afford(cost):
		return "Pas assez d'argent pour les pizzas (%s). L'équipe mangera des promesses." % Money.format(cost)
	if cost > 0:
		ledger.debit(cost, &"salaries", "Fête d'équipe (pizzas, karaoké, un GPU en piñata)", tick)
	morale.throw_party(settings.morale, day)
	return ""


func find_employee(id: int) -> Employee:
	for employee: Employee in employees:
		if employee.id == id:
			return employee
	return null


func find_candidate(id: int) -> Employee:
	for candidate: Employee in candidates:
		if candidate.id == id:
			return candidate
	return null


## Renouvelle les candidats si la semaine est passée (ou s'il n'y en a jamais eu).
func refresh_candidates(settings: StaffSettings, tier_index: int, day: int) -> void:
	if refreshed_day >= 0 and day - refreshed_day < settings.refresh_days:
		return
	refreshed_day = day
	candidates.clear()
	var roles: Array[StaffRole] = settings.roles.filter(func(role: StaffRole) -> bool: return role.min_tier <= tier_index)
	var quirks: Array[StaffQuirk] = settings.open_quirks()
	if roles.is_empty() or quirks.is_empty():
		return
	for i: int in settings.candidates:
		var role: StaffRole = roles[rng.next_int_range(0, roles.size() - 1)]
		var quirk: StaffQuirk = quirks[rng.next_int_range(0, quirks.size() - 1)]
		var name: String = _fresh_name(settings)
		candidates.append(Employee.new(_take_id(), name, role.id, quirk.id,
				rng.next_int_range(role.salary_cents.x, role.salary_cents.y)))


## Prénom et nom tirés au hasard, sans doublon parmi l'équipe et les candidats.
func _fresh_name(settings: StaffSettings) -> String:
	var name: String = ""
	for attempt: int in 8:
		name = "%s %s" % [Provider.pick_line(settings.first_names, rng), Provider.pick_line(settings.last_names, rng)]
		if not _name_taken(name):
			return name
	return name


func _name_taken(name: String) -> bool:
	for person: Employee in candidates + employees:
		if person.name == name:
			return true
	return false


## Embauche un candidat de la semaine.
func hire(candidate_id: int, settings: StaffSettings, day: int) -> String:
	var candidate: Employee = find_candidate(candidate_id)
	if candidate == null:
		return "Ce candidat a accepté une offre ailleurs (ou n'a jamais existé)."
	if employees.size() >= settings.max_staff:
		return "Le garage est plein : %d personnes, c'est le maximum avant que quelqu'un dorme dans le rack." % settings.max_staff
	candidates.erase(candidate)
	candidate.hired_day = day
	employees.append(candidate)
	return ""


## Ajoute directement quelqu'un à l'équipe (recrutement par l'histoire).
func add_special(name: String, role_id: StringName, quirk_id: StringName, salary_cents: int, day: int) -> Employee:
	var employee: Employee = Employee.new(_take_id(), name, role_id, quirk_id, salary_cents)
	employee.hired_day = day
	employees.append(employee)
	return employee


## Départ volontaire (débauché, reconversion) : pas d'indemnité.
func leave(employee_id: int) -> void:
	var employee: Employee = find_employee(employee_id)
	if employee != null:
		employees.erase(employee)


## Licencie un employé : il part avec son indemnité (et l'agrafeuse).
func fire(employee_id: int, settings: StaffSettings, ledger: Ledger, tick: int) -> String:
	var employee: Employee = find_employee(employee_id)
	if employee == null:
		return "Cette personne ne travaille pas ici."
	var severance: int = employee.salary_cents * settings.severance_days
	if severance > 0:
		ledger.debit(severance, &"salaries", "Indemnité de départ : %s" % employee.name, tick)
	employees.erase(employee)
	if settings.morale != null and not employees.is_empty():
		morale.change(-settings.morale.fire_penalty)
	return ""


## Fin de journée : salaires, réputation apportée par l'équipe, et parfois une anecdote.
func end_day(settings: StaffSettings, ledger: Ledger, reputation: Reputation, tick: int, report: DayReport,
		cash_scale: float = 1.0) -> void:
	if employees.is_empty():
		return
	var payroll: int = payroll_cents()
	if payroll > 0:
		ledger.debit(payroll, &"salaries", "Salaires de l'équipe", tick)
		report.add_expense(payroll, "Salaires (%d personne%s) : %s" % [employees.size(), "s" if employees.size() > 1 else "",
				Money.format_signed(-payroll)])
	var drip: float = effects(settings).value(StaffEffects.REPUTATION_PER_DAY)
	if not is_zero_approx(drip):
		reputation.change(drip)
	if rng.chance(settings.event_chance_per_day):
		report.lines.append("Équipe · %s" % anecdote(settings))
	var happened: String = TeamEvents.roll(settings, self, ledger, reputation, rng, tick, cash_scale)
	if not happened.is_empty():
		report.lines.append("Équipe · %s" % happened)
	_end_day_morale(settings, report)


## Le moral bouge chaque soir ; trop bas, quelqu'un claque la porte.
func _end_day_morale(settings: StaffSettings, report: DayReport) -> void:
	if settings.morale == null:
		return
	morale.end_day(settings.morale, report.outages)
	if morale.take_low_warning(settings.morale):
		report.lines.append("Équipe · Le moral passe sous %d. Quelqu'un a mis son statut LinkedOut sur « À l'écoute d'opportunités ». Une fête d'équipe aiderait." % roundi(settings.morale.low_threshold))
	if employees.is_empty() or not morale.is_low(settings.morale) or not rng.chance(settings.morale.quit_chance_low):
		return
	var employee: Employee = employees[rng.next_int_range(0, employees.size() - 1)]
	employees.erase(employee)
	report.staff_quits += 1
	report.lines.append("Équipe · %s" % Provider.pick_line(settings.morale.quit_lines, rng).replace("{name}", employee.name))


## Une anecdote sur un employé au hasard (son métier ou son trait).
func anecdote(settings: StaffSettings) -> String:
	var employee: Employee = employees[rng.next_int_range(0, employees.size() - 1)]
	var lines: PackedStringArray = PackedStringArray()
	var role: StaffRole = settings.find_role(employee.role_id)
	var quirk: StaffQuirk = settings.find_quirk(employee.quirk_id)
	if role != null:
		lines.append_array(role.lines)
	if quirk != null:
		lines.append_array(quirk.lines)
	return Provider.pick_line(lines, rng).replace("{name}", employee.name)


func _take_id() -> int:
	var id: int = next_id
	next_id += 1
	return id


func to_dict() -> Dictionary:
	var team: Array[Dictionary] = []
	for employee: Employee in employees:
		team.append(employee.to_dict())
	var pool: Array[Dictionary] = []
	for candidate: Employee in candidates:
		pool.append(candidate.to_dict())
	return {"employees": team, "candidates": pool, "next_id": next_id, "refreshed_day": refreshed_day, "rng": rng.to_dict(),
			"morale": morale.to_dict()}


func load_dict(data: Dictionary) -> void:
	employees.clear()
	candidates.clear()
	for raw: Dictionary in SaveRead.dicts(data, "employees"):
		employees.append(Employee.from_dict(raw))
	for raw: Dictionary in SaveRead.dicts(data, "candidates"):
		candidates.append(Employee.from_dict(raw))
	next_id = maxi(1, SaveRead.int_of(data, "next_id", 1))
	refreshed_day = SaveRead.int_of(data, "refreshed_day", -1)
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	if data.has("morale"):
		morale.load_dict(SaveRead.dict(data, "morale"))
