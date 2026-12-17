class_name EventDirector
extends RefCounted
## Tire au plus un événement par soir, l'applique et suit ses effets dans le
## temps. Il a son propre RNG, seedé depuis la partie.

const SEED_SALT: int = 0xE7E7
const MAX_HISTORY: int = 30

var rng: RngService
## Faux pour une partie sans événement aléatoire (les déclenchements manuels restent possibles).
var enabled: bool = true
var effects: Array[ActiveEffect] = []
## Événements passés, le plus récent en premier.
var history: Array[String] = []


static func create(seed_value: int) -> EventDirector:
	var director: EventDirector = EventDirector.new()
	director.rng = RngService.new(seed_value ^ SEED_SALT)
	return director


## Tire l'événement du soir (ou rien) et applique ses effets immédiats.
func roll(company: Company, day: int, tick: int, report: DayReport) -> EventDef:
	effects = effects.filter(func(item: ActiveEffect) -> bool: return item.last_day >= day)
	if not enabled:
		return null
	for def: EventDef in company.data.events.all():
		if day < def.min_day or (def.needs_team() and company.staff.employees.is_empty()):
			continue
		if not rng.chance(def.chance_per_day):
			continue
		trigger(def, company, day, tick, report)
		return def
	return null


## Déclenche un événement précis (aussi utilisé par les tests).
func trigger(def: EventDef, company: Company, day: int, tick: int, report: DayReport) -> void:
	var line: String = Provider.pick_line(def.lines, rng)
	var cash_cents: int = 0
	if def.effect == &"cash":
		cash_cents = roundi(absf(def.value) * 100.0 * company.data.events.cash_scale(company.tier.index))
		line = line.replace(EventCatalog.AMOUNT_TAG, Money.format(cash_cents))
	report.events.append(def.id)
	report.lines.append("Événement · %s" % line)
	history.push_front("Jour %d · %s" % [day + 1, line])
	if history.size() > MAX_HISTORY:
		history.resize(MAX_HISTORY)
	company.market.add_news("Jour %d · %s" % [day + 1, line])
	match def.effect:
		&"reputation":
			company.reputation.change(def.value)
		&"morale":
			company.staff.morale.change(def.value)
		&"cash":
			if def.value >= 0.0:
				company.ledger.credit(cash_cents, &"event", def.name, tick)
			else:
				company.ledger.debit(cash_cents, &"event", def.name, tick)
		&"rival_penalty":
			var rival: NpcCompany = company.market.find_rival(def.target)
			if rival != null:
				for bench_id: StringName in rival.latest().scores:
					rival.latest().scores[bench_id] = maxf(0.0, rival.latest().scores[bench_id] - def.value)
		&"rival_boost":
			var boosted: NpcCompany = company.market.find_rival(def.target)
			if boosted != null:
				for bench_id: StringName in boosted.latest().scores:
					var bench: BenchDef = company.data.benches.find(bench_id)
					var ceiling: float = bench.ceiling - 0.5 if bench != null else 99.5
					boosted.latest().scores[bench_id] = minf(ceiling, boosted.latest().scores[bench_id] + def.value)
		_:
			effects.append(ActiveEffect.new(def, day))


## Met en panne les machines touchées par un événement en cours.
func apply_outages(deployments: Array[Deployment], day: int) -> void:
	for item: ActiveEffect in effects:
		if not item.is_active(day):
			continue
		for deployment: Deployment in deployments:
			if item.effect == &"home_outage" and not deployment.is_rented():
				deployment.down_reason = "panne de courant au garage"
			elif item.effect == &"provider_outage" and deployment.is_rented() and deployment.rental.provider_id == item.target:
				deployment.down_reason = "hébergeur temporairement inexistant"


## Produit des multiplicateurs actifs de cet effet ce jour-là (1 s'il n'y en a pas).
func multiplier(effect: StringName, day: int) -> float:
	var result: float = 1.0
	for item: ActiveEffect in effects:
		if item.effect == effect and item.is_active(day):
			result *= item.value
	return result


func is_active(effect: StringName, day: int) -> bool:
	for item: ActiveEffect in effects:
		if item.effect == effect and item.is_active(day):
			return true
	return false
