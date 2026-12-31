class_name Robots
extends RefCounted
## L'atelier de robots de l'entreprise : le joueur conçoit des gammes (corps,
## métier, cerveau tiré d'un modèle), les fabrique, puis chaque soir les robots
## travaillent. Ils rapportent selon la qualité de leur cerveau et la place sur
## le marché, coûtent un peu d'entretien, et font parfois des bêtises.

const RNG_SALT: int = 0x0B07
## Part du prix rendue quand on démonte une gamme.
const SCRAP_SHARE: float = 0.3
## Chance qu'une gamme raconte sa journée dans le bilan du soir.
const STORY_CHANCE: float = 0.25

var lines: Array[RobotLine] = []
var rng: RngService
var _next_id: int = 1
var built_total: int = 0
var incidents_total: int = 0
## Commandes de flotte des grandes entreprises.
var fleet: FleetOrders
## Agences ouvertes dans d'autres villes.
var agencies: RobotAgencies = RobotAgencies.new()


static func create(seed_value: int) -> Robots:
	var robots: Robots = Robots.new()
	robots.rng = RngService.new(seed_value ^ RNG_SALT)
	robots.fleet = FleetOrders.create(seed_value)
	return robots


# --- Lecture ------------------------------------------------------------------

## Numéro de la prochaine gamme (les gammes conçues depuis le début, plus un).
func next_id() -> int:
	return _next_id


func find(line_id: int) -> RobotLine:
	for line: RobotLine in lines:
		if line.id == line_id:
			return line
	return null


func units_total() -> int:
	var total: int = 0
	for line: RobotLine in lines:
		total += line.units
	return total


func building_total() -> int:
	var total: int = 0
	for line: RobotLine in lines:
		total += line.building()
	return total


func daily_revenue_cents() -> int:
	var total: int = 0
	for line: RobotLine in lines:
		total += line.last_revenue_cents
	return total


## Qualité du cerveau d'une gamme (0 si le modèle a disparu).
func quality_of(company: Company, line: RobotLine) -> float:
	return RobotBrain.quality(company.find_model(line.model_id), company.data.quantizations.find(line.quant_id), company.data)


## Robots de tout l'atelier qui font ce métier sur le marché libre (pour le
## partager) : ceux loués par une commande de flotte n'y sont pas.
func units_on_job(job_id: StringName) -> int:
	var total: int = 0
	for line: RobotLine in lines:
		if line.job_id == job_id:
			total += market_units(line)
	return total


## Robots d'une gamme qui travaillent sur le marché libre.
func market_units(line: RobotLine) -> int:
	return maxi(0, line.units - fleet.reserved_on(line.id))


## Ce qu'une gamme rapporterait par jour et par robot, marché libre.
func expected_pay_cents(company: Company, line: RobotLine) -> int:
	var job: RobotJob = company.data.robots.find_job(line.job_id)
	if job == null:
		return 0
	return RobotYield.net_cents(company, job, quality_of(company, line), RobotCareer.rank(company.data.robots, line))


## Un nom de robot au hasard, pour le joueur qui manque d'inspiration.
func random_name(settings: RobotSettings) -> String:
	return Provider.pick_line(settings.names, rng) if not settings.names.is_empty() else "Robot"


# --- Actions du joueur --------------------------------------------------------

## Conçoit une gamme. Renvoie l'erreur, ou "" (la gamme est la dernière de `lines`).
func design(company: Company, name: String, chassis_id: StringName, job_id: StringName,
		model_id: StringName, quant_id: StringName) -> String:
	var settings: RobotSettings = company.data.robots
	var chassis: RobotChassis = settings.find_chassis(chassis_id)
	if chassis == null:
		return "Ce corps de robot n'existe pas."
	if chassis.min_tier > company.tier.index:
		return "%s demande le palier « %s »." % [chassis.name, company.data.tiers.at(chassis.min_tier).name]
	if not chassis.jobs.has(job_id):
		return "%s ne sait pas faire ce métier." % chassis.name
	var model: ModelSpec = company.find_model(model_id)
	var quant: Quantization = company.data.quantizations.find(quant_id)
	if model == null or quant == null:
		return "Choisissez un cerveau (un modèle et sa quantification)."
	if not RobotBrain.fits(chassis, model, quant):
		return "%s en %s ne tient pas dans la puce de %s (%.0f Go max, il en faut %.1f)." % [
				model.name, quant.label, chassis.name, chassis.memory_gb, RobotBrain.memory_gb(model, quant)]
	if lines.size() >= settings.max_lines:
		return "L'atelier est plein : %d gammes au maximum. Démontez-en une." % settings.max_lines
	var clean: String = name.strip_edges().left(28)
	if clean.is_empty():
		return "Donnez un nom à votre robot (il y tient beaucoup)."
	var line: RobotLine = RobotLine.new()
	line.id = _next_id
	_next_id += 1
	line.name = clean
	line.chassis_id = chassis_id
	line.job_id = job_id
	line.model_id = model_id
	line.quant_id = quant_id
	lines.append(line)
	return ""


## Lance la fabrication de `count` robots, payés tout de suite.
func build(company: Company, line_id: int, count: int, day: int, tick: int) -> String:
	var line: RobotLine = find(line_id)
	if line == null:
		return "Gamme inconnue."
	var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id)
	if count <= 0 or chassis == null:
		return "Rien à fabriquer."
	if company.is_bankrupt():
		return "Une entreprise en faillite ne fabrique plus rien, même pas des excuses."
	var room: int = company.data.robots.max_units_per_line - line.units - line.building()
	if count > room:
		return "Pas plus de %d robots par gamme." % company.data.robots.max_units_per_line
	var cost: int = RobotYield.price_cents(company, chassis) * count
	if not company.sandbox and not company.ledger.can_afford(cost):
		return "Pas assez d'argent : il faut %s." % Money.format(cost)
	company.ledger.debit(cost, &"robots", "Fabrication : %d × %s « %s »" % [count, chassis.name, line.name], tick)
	company.stats.invested_cents += roundi(cost * SCRAP_SHARE)
	for index: int in count:
		line.pending.append(day + chassis.build_days)
	built_total += count
	return ""


## Change le métier d'une gamme (le corps doit savoir le faire). Elle repart
## presque de zéro : passer la serpillière n'apprend pas à piloter un drone.
func set_job(company: Company, line_id: int, job_id: StringName) -> String:
	var line: RobotLine = find(line_id)
	var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id) if line != null else null
	if chassis == null or not chassis.jobs.has(job_id):
		return "Ce robot ne sait pas faire ce métier."
	if line.job_id != job_id:
		if fleet.reserved_on(line.id) > 0:
			return "« %s » honore une commande de flotte : son métier attendra la fin." % line.name
		RobotCareer.forget(line, RobotCareer.NEW_JOB_KEEP)
	line.job_id = job_id
	return ""


## Flashe un nouveau cerveau sur toute la gamme (gratuit, mais il doit
## tenir, et la gamme oublie une partie de son métier).
func reflash(company: Company, line_id: int, model_id: StringName, quant_id: StringName) -> String:
	var line: RobotLine = find(line_id)
	if line == null:
		return "Gamme inconnue."
	var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id)
	var model: ModelSpec = company.find_model(model_id)
	var quant: Quantization = company.data.quantizations.find(quant_id)
	if not RobotBrain.fits(chassis, model, quant):
		return "Ce cerveau ne tient pas dans la puce."
	if line.model_id != model_id and line.units > 0:
		RobotCareer.forget(line, RobotCareer.REFLASH_KEEP)
	line.model_id = model_id
	line.quant_id = quant_id
	return ""


## Démonte une gamme : ses robots (même en fabrication) sont revendus au tiers du prix.
func scrap(company: Company, line_id: int, tick: int) -> String:
	var line: RobotLine = find(line_id)
	if line == null:
		return "Gamme inconnue."
	var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id)
	var refund: int = roundi(chassis.price_cents * (line.units + line.building()) * SCRAP_SHARE) if chassis != null else 0
	if refund > 0:
		company.ledger.credit(refund, &"robots", "Robots « %s » revendus en pièces détachées" % line.name, tick)
		company.stats.invested_cents = maxi(0, company.stats.invested_cents - refund)
	lines.erase(line)
	return ""


# --- Temps --------------------------------------------------------------------

func end_day(company: Company, day: int, tick: int, report: DayReport) -> void:
	var settings: RobotSettings = company.data.robots
	for line: RobotLine in lines:
		_deliver(line, day + 1, settings, report)
	fleet.end_day(company, day, tick, report)
	for line: RobotLine in lines.duplicate():
		if line.units > 0:
			_work(company, line, tick, report)
	agencies.end_day(company, tick, rng, report)


func _deliver(line: RobotLine, ready_day: int, settings: RobotSettings, report: DayReport) -> void:
	var done: int = 0
	for at: int in line.pending.duplicate():
		if at <= ready_day:
			line.pending.erase(at)
			done += 1
	if done > 0:
		line.units += done
		var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
		report.lines.append("Atelier : %d %s « %s » %s de la chaîne." % [done, chassis.name if chassis != null else "robots",
				line.name, "sort" if done == 1 else "sortent"])


func _work(company: Company, line: RobotLine, tick: int, report: DayReport) -> void:
	var settings: RobotSettings = company.data.robots
	var job: RobotJob = settings.find_job(line.job_id)
	var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
	if job == null or chassis == null:
		line.last_revenue_cents = 0
		return
	var quality: float = quality_of(company, line)
	var success: float = RobotYield.success(company, job, quality)
	var rank: RobotRank = RobotCareer.rank(settings, line)
	var crowd: int = units_on_job(job.id)
	var share: float = minf(1.0, float(RobotYield.market(company, job)) / float(maxi(crowd, 1)))
	var revenue: int = roundi(RobotYield.pay_cents(company, job, rank) * market_units(line) * success * share)
	var upkeep: int = roundi(revenue * RobotYield.upkeep_share(company))
	line.last_success = success
	line.last_revenue_cents = revenue - upkeep
	line.earned_cents += revenue - upkeep
	if revenue > 0:
		company.ledger.credit(revenue, &"robots", "Robots « %s » : %s" % [line.name, job.name], tick)
		report.add_income(revenue, "Robots « %s » (%d × %s, %s) : %s" % [line.name, line.units, chassis.name,
				job.name.to_lower(), Money.format_signed(revenue)])
	if upkeep > 0:
		company.ledger.debit(upkeep, &"robots", "Entretien des robots « %s »" % line.name, tick)
		report.expenses_cents += upkeep
	if rng.chance(STORY_CHANCE) and not job.lines.is_empty():
		report.lines.append(_fill(Provider.pick_line(job.lines, rng), line, chassis, 0))
	_maybe_incident(company, line, job, chassis, success, tick, report)
	var promoted: RobotRank = RobotCareer.work_day(settings, line)
	if promoted != null:
		report.lines.append("RoboFab : « %s » passe « %s » (paie %+.0f %%, moins de bêtises)." % [line.name, promoted.name,
				(promoted.pay - 1.0) * 100.0])


func _maybe_incident(company: Company, line: RobotLine, job: RobotJob, chassis: RobotChassis,
		success: float, tick: int, report: DayReport) -> void:
	var weight: float = (1.0 + 2.0 * (1.0 - success)) * clampf(line.units / 5.0, 0.4, 2.0) * RobotYield.incident_factor(company, line)
	for incident: RobotIncident in job.incidents:
		if not rng.chance(minf(0.6, incident.chance * weight)):
			continue
		incidents_total += 1
		var amount: int = 0
		match incident.effect:
			RobotIncident.CASH:
				amount = roundi(absf(incident.value) * Provider.CENTS_PER_EURO)
				company.ledger.debit(amount, &"robots", "Bêtise des robots « %s »" % line.name, tick)
				report.expenses_cents += amount
			RobotIncident.REPUTATION:
				report.reputation_delta += company.reputation.change(incident.value)
			RobotIncident.LOSE_ROBOT:
				var lost: int = mini(line.units, maxi(1, int(incident.value)))
				line.units -= lost
				line.lost += lost
		report.lines.append(_fill(Provider.pick_line(incident.lines, rng), line, chassis, amount))
		return


static func _fill(text: String, line: RobotLine, chassis: RobotChassis, amount_cents: int) -> String:
	return text.replace("{robot}", "« %s »" % line.name).replace("{chassis}", chassis.name) \
			.replace("{amount}", Money.format(amount_cents))


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var raw: Array[Dictionary] = []
	for line: RobotLine in lines:
		raw.append(line.to_dict())
	return {"lines": raw, "next_id": _next_id, "rng": rng.to_dict(), "built_total": built_total,
			"incidents_total": incidents_total, "fleet": fleet.to_dict(),
			"agencies": agencies.to_dict()}


func load_dict(data: Dictionary) -> void:
	lines.clear()
	for raw: Dictionary in SaveRead.dicts(data, "lines"):
		lines.append(RobotLine.from_dict(raw))
	_next_id = SaveRead.int_of(data, "next_id", lines.size() + 1)
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	built_total = SaveRead.int_of(data, "built_total")
	incidents_total = SaveRead.int_of(data, "incidents_total")
	if data.has("fleet"):
		fleet.load_dict(SaveRead.dict(data, "fleet"))
	agencies.load_dict(SaveRead.dict(data, "agencies"))
