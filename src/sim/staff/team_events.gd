class_name TeamEvents
extends RefCounted
## Tire et applique les événements d'équipe en fin de journée. Pur : tout
## passe par les objets reçus.


## Événements possibles aujourd'hui, avec pour chacun les employés visables.
static func candidates(settings: StaffSettings, staff: Staff) -> Array[TeamEvent]:
	var result: Array[TeamEvent] = []
	for event: TeamEvent in settings.team_events:
		if event.weight > 0.0 and staff.employees.size() >= event.min_staff and not targets(event, staff).is_empty():
			result.append(event)
	return result


static func targets(event: TeamEvent, staff: Staff) -> Array[Employee]:
	return staff.employees.filter(func(employee: Employee) -> bool: return event.fits(employee))


## Tente un événement (selon la probabilité du jour). Renvoie la ligne du
## rapport, ou "" s'il ne s'est rien passé.
static func roll(settings: StaffSettings, staff: Staff, ledger: Ledger, reputation: Reputation,
		rng: RngService, tick: int, cash_scale: float = 1.0) -> String:
	if staff.employees.is_empty() or not rng.chance(settings.team_event_chance_per_day):
		return ""
	var pool: Array[TeamEvent] = candidates(settings, staff)
	if pool.is_empty():
		return ""
	var event: TeamEvent = _pick(pool, rng)
	var who: Array[Employee] = targets(event, staff)
	return apply(event, who[rng.next_int_range(0, who.size() - 1)], staff, ledger, reputation, rng, tick, cash_scale)


## Applique `event` à `employee` et renvoie la ligne du rapport. Les montants
## sont multipliés par `cash_scale` (il grandit avec le palier de l'entreprise).
static func apply(event: TeamEvent, employee: Employee, staff: Staff, ledger: Ledger, reputation: Reputation,
		rng: RngService, tick: int, cash_scale: float = 1.0) -> String:
	var line: String = Provider.pick_line(event.lines, rng).replace("{name}", employee.name)
	match event.effect:
		&"cash":
			var cents: int = roundi(event.value * Provider.CENTS_PER_EURO * maxf(0.0, cash_scale))
			if cents > 0:
				ledger.credit(cents, &"staff_event", line, tick)
			elif cents < 0:
				ledger.debit(mini(-cents, maxi(0, ledger.balance_cents())), &"staff_event", line, tick)
			if cents != 0:
				line += " (%s)" % Money.format_signed(cents)
		&"reputation":
			reputation.change(event.value)
		&"quit":
			staff.leave(employee.id)
		&"raise":
			var before: int = employee.salary_cents
			employee.salary_cents = maxi(before, roundi(float(before) * maxf(1.0, event.value)))
			line += " (salaire : %s par jour)" % Money.format(employee.salary_cents)
	if not is_zero_approx(event.reputation):
		reputation.change(event.reputation)
	if not is_zero_approx(event.morale):
		staff.morale.change(event.morale)
	return line


static func _pick(pool: Array[TeamEvent], rng: RngService) -> TeamEvent:
	var total: float = 0.0
	for event: TeamEvent in pool:
		total += event.weight
	var roll_value: float = rng.next_float() * total
	for event: TeamEvent in pool:
		roll_value -= event.weight
		if roll_value <= 0.0:
			return event
	return pool[pool.size() - 1]
