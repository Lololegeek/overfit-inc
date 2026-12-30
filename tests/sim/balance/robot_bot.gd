extends RefCounted
## Complément du joueur automatique : il tient l'atelier de robots comme un
## joueur attentif. Il attend que RoboFab arrive (niveau de l'entreprise),
## grave le meilleur cerveau qui tient dans chaque puce, ouvre les métiers les
## plus vite rentabilisés sans déborder du marché, et prend les commandes de
## flotte que ses gammes peuvent honorer. Il ne triche jamais.

## Au-delà, un robot met trop longtemps à se rembourser.
const MAX_PAYBACK_DAYS: float = 45.0
## Part de la trésorerie qu'il accepte de mettre dans les robots un jour donné.
const DAILY_BUDGET: float = 0.1
const MIN_BRAIN_GAIN: float = 3.0
## Villes où il s'installe, dans l'ordre, dès que l'atelier tourne.
var cities: Array[StringName] = [&"lille", &"berlin", &"vegas"]

## Jour où la première gamme est sortie (-1 : jamais).
var first_day: int = -1


func play_day(company: Company, day: int, tick: int) -> void:
	if not CompanyLevel.has(company, &"robofab"):
		return
	var robots: Robots = company.robots
	for line: RobotLine in robots.lines:
		var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id)
		var brain: Array = best_brain(company, chassis)
		# Un cerveau à peine meilleur ne vaut pas le métier oublié.
		if not brain.is_empty() and float(brain[0]) > robots.quality_of(company, line) + MIN_BRAIN_GAIN:
			robots.reflash(company, line.id, brain[1], brain[2])
	_open_line(company, day, tick)
	_open_agency(company, tick)
	_grow(company, day, tick)
	for order: FleetOrder in robots.fleet.offers():
		_answer(company, order, day, tick)


## Prend la commande si une gamme peut, sinon fabrique ce qui manque quand la
## commande rembourse à elle seule les robots en plus.
func _answer(company: Company, order: FleetOrder, day: int, tick: int) -> void:
	var robots: Robots = company.robots
	for line: RobotLine in robots.lines:
		if robots.fleet.accept(company, order.id, line.id).is_empty():
			return
	var worth: int = order.pay_cents * order.units * order.days_total + order.bonus_cents
	for line: RobotLine in robots.lines:
		var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id)
		if not chassis.jobs.has(order.job_id) or robots.quality_of(company, line) < order.min_quality:
			continue
		var missing: int = order.units - (line.units - robots.fleet.reserved_on(line.id)) - line.building()
		var cost: int = missing * RobotYield.price_cents(company, chassis)
		if missing > 0 and cost < worth and cost < company.ledger.balance_cents() / 3:
			robots.build(company, line.id, missing, day, tick)
			return


func _open_agency(company: Company, tick: int) -> void:
	for id: StringName in cities:
		var agency: AgencyDef = company.data.robots.find_agency(id)
		if not company.robots.agencies.is_open(id):
			if not company.robots.lines.is_empty() and company.ledger.balance_cents() > agency.price_cents * 3:
				company.robots.agencies.open_agency(company, id, tick)
			return


## [qualité, modèle, quantification] du meilleur cerveau qui tient, ou [].
func best_brain(company: Company, chassis: RobotChassis) -> Array:
	var best: Array = []
	for model: ModelSpec in company.all_models():
		var quant: Quantization = RobotBrain.best_quant(chassis, model, company.data)
		if quant == null:
			continue
		var quality: float = RobotBrain.quality(model, quant, company.data)
		if best.is_empty() or quality > float(best[0]):
			best = [quality, model.id, quant.id]
	return best


## Jours pour rembourser un robot (sans les bêtises ni les commandes de flotte).
func payback(company: Company, chassis: RobotChassis, job: RobotJob, quality: float) -> float:
	var net: int = RobotYield.net_cents(company, job, quality, company.data.robots.ranks[0])
	return RobotYield.price_cents(company, chassis) / maxf(net, 1.0)


func _open_line(company: Company, day: int, tick: int) -> void:
	var robots: Robots = company.robots
	var settings: RobotSettings = company.data.robots
	if robots.lines.size() >= settings.max_lines:
		return
	var best: Array = []
	var best_gain: float = 0.0
	for chassis: RobotChassis in settings.chassis:
		if chassis.min_tier > company.tier.index:
			continue
		var brain: Array = best_brain(company, chassis)
		if brain.is_empty():
			continue
		for job_id: StringName in chassis.jobs:
			if robots.lines.any(func(line: RobotLine) -> bool: return line.job_id == job_id):
				continue
			var job: RobotJob = settings.find_job(job_id)
			var days: float = payback(company, chassis, job, float(brain[0]))
			var gain: float = job.pay_cents * job.success(float(brain[0])) * RobotYield.market(company, job)
			if days <= MAX_PAYBACK_DAYS and gain > best_gain and company.ledger.balance_cents() > chassis.price_cents * 8:
				best = [chassis.id, job_id, brain[1], brain[2]]
				best_gain = gain
	if not best.is_empty() and robots.design(company, "Bot %d" % robots.next_id(), best[0], best[1], best[2], best[3]).is_empty():
		if first_day < 0:
			first_day = day
		robots.lines.back().prototype = true
		robots.build(company, robots.lines.back().id, 1, day, tick)


func _grow(company: Company, day: int, tick: int) -> void:
	var robots: Robots = company.robots
	var settings: RobotSettings = company.data.robots
	var budget: int = roundi(company.ledger.balance_cents() * DAILY_BUDGET)
	for line: RobotLine in robots.lines:
		var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
		var job: RobotJob = settings.find_job(line.job_id)
		if payback(company, chassis, job, robots.quality_of(company, line)) > MAX_PAYBACK_DAYS:
			continue
		var room: int = RobotYield.market(company, job) + robots.fleet.reserved_on(line.id) - line.units - line.building()
		room = mini(room, settings.max_units_per_line - line.units - line.building())
		var count: int = mini(room, budget / maxi(RobotYield.price_cents(company, chassis), 1))
		if count > 0 and robots.build(company, line.id, count, day, tick).is_empty():
			budget -= RobotYield.price_cents(company, chassis) * count
