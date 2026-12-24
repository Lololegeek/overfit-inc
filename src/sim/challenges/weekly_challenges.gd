class_name WeeklyChallenges
extends RefCounted
## Défi de la semaine : un petit objectif de 7 jours, tiré au hasard, avec une
## prime en argent (qui grandit avec le palier) et un peu de hype.

const RNG_SALT: int = 0x7EE4

var rng: RngService
var current: StringName = &""
## Premier jour du défi ; il se termine le soir du jour start_day + 6.
var start_day: int = 0
## Valeur du compteur au début du défi.
var start_value: float = 0.0
## Seuil figé au tirage (le palier peut changer pendant la semaine).
var target: float = 0.0
var done: bool = false
var completed: int = 0
## Dernier jour où un défi a été réussi (pour Pioupiou).
var last_win_day: int = -1
var failed: int = 0


static func create(seed_value: int) -> WeeklyChallenges:
	var challenges: WeeklyChallenges = WeeklyChallenges.new()
	challenges.rng = RngService.new(seed_value ^ RNG_SALT)
	return challenges


func active() -> bool:
	return not current.is_empty()


## Dernier jour du défi en cours.
func last_day() -> int:
	return start_day + ChallengeCatalog.WEEK_DAYS - 1


## Progression du défi en cours (la hausse du compteur depuis le début).
func progress(def: ChallengeDef, company: Company) -> float:
	return def.condition.measure(company) - start_value


## Prime du défi au palier actuel.
static func reward_cents(def: ChallengeDef, company: Company) -> int:
	return roundi(def.reward_cash_cents * company.data.events.cash_scale(company.tier.index))


## « 2 / 3 contrats », « 1 panne sur 2 au maximum »…
func progress_text(def: ChallengeDef, company: Company) -> String:
	var value: float = progress(def, company)
	if def.condition.type == GoalCondition.CASH_EUR:
		return "%s / %s" % [Money.format(roundi(value * 100.0)), Money.format(roundi(target * 100.0))]
	if def.mode == ChallengeDef.CAP:
		if int(target) == 0:
			return "%d (zéro toléré)" % maxi(0, int(value))
		return "%d sur %d au maximum" % [maxi(0, int(value)), int(target)]
	return "%d / %d" % [maxi(0, int(value)), ceili(target)]


## Fin de journée : prime si le défi est réussi, puis nouveau défi en fin de semaine.
func end_day(catalog: ChallengeCatalog, company: Company, day: int, tick: int, report: DayReport) -> void:
	if company.sandbox or catalog.list.is_empty():
		return
	var def: ChallengeDef = catalog.find(current)
	var previous: StringName = current
	if def != null and day >= start_day:
		var value: float = progress(def, company)
		if def.mode == ChallengeDef.GAIN and not done and value >= target:
			_win(def, company, day, tick, report)
		if day >= last_day():
			if def.mode == ChallengeDef.CAP and value <= target:
				_win(def, company, day, tick, report)
			elif not done:
				failed += 1
				report.lines.append("Défi de la semaine raté : %s. Un nouveau défi arrive demain." % def.title)
			current = &""
	if current.is_empty() and day + 1 >= catalog.first_day and CompanyLevel.has(company, &"challenges"):
		var started: ChallengeDef = _start(catalog, company, day + 1, previous)
		if started != null:
			report.lines.append("Nouveau défi de la semaine : %s (prime %s, à voir dans Objectifs)." % [started.title, Money.format(reward_cents(started, company))])


## Tire le défi qui commence le jour `day` (son compteur part de maintenant),
## différent de celui de la semaine passée.
func _start(catalog: ChallengeCatalog, company: Company, day: int, previous: StringName) -> ChallengeDef:
	var choices: Array[ChallengeDef] = catalog.available(company.tier.index, previous, company)
	if choices.is_empty():
		return null
	var def: ChallengeDef = choices[rng.next_int_range(0, choices.size() - 1)]
	current = def.id
	start_day = day
	start_value = def.condition.measure(company)
	target = def.target(company.data.events.cash_scale(company.tier.index))
	done = false
	return def


func _win(def: ChallengeDef, company: Company, day: int, tick: int, report: DayReport) -> void:
	done = true
	last_win_day = day
	completed += 1
	var reward: int = reward_cents(def, company)
	if reward > 0:
		company.ledger.credit(reward, &"challenge", "Défi de la semaine : %s" % def.title, tick)
	company.funding.add_hype(def.reward_hype)
	report.lines.append("Défi de la semaine réussi : %s (+%s)." % [def.title, Money.format(reward)])


func to_dict() -> Dictionary:
	return {"rng": rng.to_dict(), "current": String(current), "start_day": start_day, "start_value": start_value,
			"target": target, "done": done, "completed": completed, "failed": failed, "last_win_day": last_win_day}


func load_dict(data: Dictionary) -> void:
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	current = SaveRead.id(data, "current")
	start_day = SaveRead.int_of(data, "start_day")
	start_value = SaveRead.float_of(data, "start_value")
	target = SaveRead.float_of(data, "target")
	done = SaveRead.bool_of(data, "done")
	completed = SaveRead.int_of(data, "completed")
	failed = SaveRead.int_of(data, "failed")
	last_win_day = SaveRead.int_of(data, "last_win_day", -1)
