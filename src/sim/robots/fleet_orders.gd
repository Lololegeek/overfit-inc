class_name FleetOrders
extends RefCounted
## Commandes de flotte : dès qu'on a une gamme de robots, de grandes
## entreprises proposent régulièrement de louer des dizaines de robots d'un
## métier pour une à deux semaines (plus au fil des paliers). On accepte en
## désignant une gamme qui a assez de robots et un cerveau assez bon. Ces
## robots quittent le marché libre, sont payés chaque jour au-dessus du marché,
## et une prime tombe à la fin. Deux jours ratés (robots perdus, cerveau
## changé pour un moins bon, gamme démontée) et le client part avec une pénalité.

const RNG_SALT: int = 0xF1EE7
## Une offre arrive deux jours après la première gamme conçue.
const FIRST_OFFER_DELAY: int = 2
const MAX_QUALITY: float = 95.0
## Écart de qualité qu'on peut combler en flashant un meilleur cerveau : un
## métier un peu au-dessus du meilleur robot reste proposé.
const REACH: float = 6.0

var orders: Array[FleetOrder] = []
var rng: RngService
var next_id: int = 1
## Jour de la prochaine offre (-1 : pas encore de gamme, rien de prévu).
var next_offer_day: int = -1
var done_total: int = 0
var failed_total: int = 0
var earned_total_cents: int = 0


static func create(seed_value: int) -> FleetOrders:
	var fleet: FleetOrders = FleetOrders.new()
	fleet.rng = RngService.new(seed_value ^ RNG_SALT)
	return fleet


# --- Lecture ------------------------------------------------------------------

func offers() -> Array[FleetOrder]:
	var result: Array[FleetOrder] = []
	for order: FleetOrder in orders:
		if order.is_offer():
			result.append(order)
	return result


func active() -> Array[FleetOrder]:
	var result: Array[FleetOrder] = []
	for order: FleetOrder in orders:
		if not order.is_offer():
			result.append(order)
	return result


func find(order_id: int) -> FleetOrder:
	for order: FleetOrder in orders:
		if order.id == order_id:
			return order
	return null


## Robots d'une gamme loués à des clients (ils ne vont pas sur le marché libre).
func reserved_on(line_id: int) -> int:
	var total: int = 0
	for order: FleetOrder in active():
		if order.line_id == line_id:
			total += order.units
	return total


## Pourquoi cette gamme ne peut pas prendre la commande, ou "" si elle peut.
func blocker(company: Company, order: FleetOrder, line: RobotLine) -> String:
	var settings: RobotSettings = company.data.robots
	var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
	if chassis == null or not chassis.jobs.has(order.job_id):
		return "« %s » ne sait pas faire ce métier." % line.name
	if line.job_id != order.job_id and reserved_on(line.id) > 0:
		return "« %s » honore déjà une commande dans un autre métier." % line.name
	var free: int = line.units - reserved_on(line.id)
	if free < order.units:
		return "« %s » n'a que %d robot%s libre%s, il en faut %d." % [line.name, free, "s" if free > 1 else "",
				"s" if free > 1 else "", order.units]
	var quality: float = company.robots.quality_of(company, line)
	if quality < order.min_quality:
		return "Le cerveau de « %s » est trop juste : qualité %.0f pour %.0f demandée." % [line.name, quality, order.min_quality]
	return ""


# --- Actions du joueur --------------------------------------------------------

## Accepte une offre avec une gamme (qui passe au métier demandé si besoin).
func accept(company: Company, order_id: int, line_id: int) -> String:
	var order: FleetOrder = find(order_id)
	if order == null or not order.is_offer():
		return "Cette offre n'est plus disponible."
	var line: RobotLine = company.robots.find(line_id)
	if line == null:
		return "Choisissez une gamme de robots."
	var reason: String = blocker(company, order, line)
	if not reason.is_empty():
		return reason
	if line.job_id != order.job_id:
		line.home_job_id = line.job_id
	line.job_id = order.job_id
	order.line_id = line.id
	order.days_left = order.days_total
	return ""


func decline(order_id: int) -> String:
	var order: FleetOrder = find(order_id)
	if order == null or not order.is_offer():
		return "Cette offre n'est plus disponible."
	orders.erase(order)
	return ""


# --- Temps --------------------------------------------------------------------

## Paie les commandes en cours, fait expirer les vieilles offres et en propose une nouvelle.
func end_day(company: Company, day: int, tick: int, report: DayReport) -> void:
	for order: FleetOrder in active():
		_settle(company, order, tick, report)
	for order: FleetOrder in offers():
		if day + 1 > order.expires_day:
			orders.erase(order)
			report.lines.append("RoboFab : %s n'a pas eu de réponse et loue ses robots ailleurs." % order.client)
	if company.robots.lines.is_empty():
		return
	if next_offer_day < 0:
		next_offer_day = day + FIRST_OFFER_DELAY
	var settings: FleetSettings = company.data.robots.fleet
	if day + 1 >= next_offer_day and offers().is_empty() and active().size() < settings.max_active:
		var order: FleetOrder = _new_offer(company, day + 1)
		if order != null:
			orders.append(order)
			next_offer_day = day + 1 + settings.every_days
			_announce(company, order, day + 1, report)


func _settle(company: Company, order: FleetOrder, tick: int, report: DayReport) -> void:
	var settings: RobotSettings = company.data.robots
	var line: RobotLine = company.robots.find(order.line_id)
	var job: RobotJob = settings.find_job(order.job_id)
	var quality: float = company.robots.quality_of(company, line) if line != null else 0.0
	var ok: bool = line != null and job != null and line.job_id == order.job_id \
			and line.units >= reserved_on(line.id) and quality >= order.min_quality
	if not ok:
		order.strikes += 1
		if order.strikes >= company.data.robots.fleet.max_strikes:
			_fail(company, order, tick, report)
		else:
			report.lines.append("RoboFab : %s n'a pas eu ses %d robots « %s » aujourd'hui. Encore un raté et il part." % [
					order.client, order.units, job.name if job != null else "?"])
		return
	var pay: int = roundi(order.pay_cents * order.units * job.success(quality))
	if pay > 0:
		company.ledger.credit(pay, &"robots", "Commande de flotte %s (%d robots)" % [order.client, order.units], tick)
		report.add_income(pay, "Commande de flotte %s : %d × « %s » : %s" % [order.client, order.units, line.name,
				Money.format_signed(pay)])
	order.earned_cents += pay
	earned_total_cents += pay
	order.days_left -= 1
	if order.days_left <= 0:
		_complete(company, order, tick, report)


func _complete(company: Company, order: FleetOrder, tick: int, report: DayReport) -> void:
	orders.erase(order)
	_send_home(company, order.line_id)
	done_total += 1
	if order.bonus_cents > 0:
		company.ledger.credit(order.bonus_cents, &"robots", "Prime de fin de commande %s" % order.client, tick)
		report.add_income(order.bonus_cents, "Prime de %s, commande de flotte livrée : %s" % [order.client,
				Money.format_signed(order.bonus_cents)])
	order.earned_cents += order.bonus_cents
	earned_total_cents += order.bonus_cents
	report.reputation_delta += company.reputation.change(company.data.robots.fleet.done_reputation)
	report.lines.append("RoboFab : commande de %s livrée, %s au total. Ils parlent de vous en réunion (en bien)." % [
			order.client, Money.format(order.earned_cents)])


func _fail(company: Company, order: FleetOrder, tick: int, report: DayReport) -> void:
	orders.erase(order)
	_send_home(company, order.line_id)
	failed_total += 1
	var penalty: int = order.bonus_cents / 2
	if penalty > 0:
		company.ledger.debit(penalty, &"robots", "Pénalité, commande de flotte %s ratée" % order.client, tick)
		report.expenses_cents += penalty
	report.reputation_delta += company.reputation.change(company.data.robots.fleet.failed_reputation)
	report.lines.append("RoboFab : %s annule sa commande de flotte (robots absents) et facture %s de pénalité." % [
			order.client, Money.format(penalty)])


## Commande finie : la gamme retrouve son métier d'avant, si rien ne la retient.
func _send_home(company: Company, line_id: int) -> void:
	var line: RobotLine = company.robots.find(line_id)
	if line == null or line.home_job_id.is_empty() or reserved_on(line_id) > 0:
		return
	line.job_id = line.home_job_id
	line.home_job_id = &""


func _new_offer(company: Company, day: int) -> FleetOrder:
	var settings: RobotSettings = company.data.robots
	var fleet: FleetSettings = settings.fleet
	# Métiers que les gammes savent faire, avec le meilleur cerveau qui peut
	# s'y mettre : on préfère ceux à portée (le client demande au moins
	# la qualité minimale du métier, plus une marge).
	var best: Dictionary[StringName, float] = {}
	for line: RobotLine in company.robots.lines:
		var chassis: RobotChassis = settings.find_chassis(line.chassis_id)
		if chassis == null:
			continue
		var quality: float = company.robots.quality_of(company, line)
		for job_id: StringName in chassis.jobs:
			if settings.find_job(job_id) != null:
				best[job_id] = maxf(float(best.get(job_id, 0.0)), quality)
	if best.is_empty():
		return null
	var jobs: Array[StringName] = []
	for job_id: StringName in best:
		if settings.find_job(job_id).min_quality + fleet.quality_margin <= best[job_id] + REACH:
			jobs.append(job_id)
	if jobs.is_empty():
		jobs.assign(best.keys())
	var job: RobotJob = settings.find_job(_pick_job(settings, jobs))
	var order: FleetOrder = FleetOrder.new()
	order.id = next_id
	next_id += 1
	order.client = Provider.pick_line(fleet.clients, rng) if not fleet.clients.is_empty() else "Un grand compte"
	order.job_id = job.id
	order.units = clampi(roundi(job.market * fleet.units_factor(company.tier.index)), 2, settings.max_units_per_line)
	order.days_total = rng.next_int_range(fleet.min_days, fleet.max_days)
	order.days_left = order.days_total
	order.pay_cents = roundi(job.pay_cents * fleet.pay_factor)
	order.bonus_cents = roundi(order.units * job.pay_cents * fleet.bonus_days)
	order.min_quality = minf(MAX_QUALITY, job.min_quality + fleet.quality_margin)
	order.expires_day = day + fleet.offer_days
	order.pitch = Provider.pick_line(fleet.pitches, rng).replace("{client}", order.client) \
			.replace("{count}", str(order.units)).replace("{job}", job.name).replace("{days}", str(order.days_total))
	return order


## Tire le métier demandé : plus il pèse d'argent, plus les grandes entreprises y
## pensent (on ne monte pas un appel d'offres pour trois coups de serpillière).
func _pick_job(settings: RobotSettings, jobs: Array[StringName]) -> StringName:
	var weights: Array[float] = []
	var total: float = 0.0
	for job_id: StringName in jobs:
		var job: RobotJob = settings.find_job(job_id)
		var weight: float = sqrt(float(job.pay_cents) * job.market)
		weights.append(weight)
		total += weight
	var roll: float = rng.next_float() * total
	for index: int in jobs.size():
		roll -= weights[index]
		if roll <= 0.0:
			return jobs[index]
	return jobs.back()


func _announce(company: Company, order: FleetOrder, day: int, report: DayReport) -> void:
	var job: RobotJob = company.data.robots.find_job(order.job_id)
	report.lines.append("RoboFab : %s veut louer %d robots « %s » pendant %d jours. Réponse dans RoboFab avant le jour %d." % [
			order.client, order.units, job.name, order.days_total, order.expires_day + 1])
	# Seule la toute première offre arrive aussi par mail, pour faire découvrir
	# les commandes sans remplir la boîte ensuite (le bilan du soir suffit).
	if order.id != 1:
		return
	var body: String = "%s\n\nCe que nous demandons :\n- %d robots « %s », cerveau de qualité %.0f au moins\n- pendant %d jours\n- %s par robot et par jour, et une prime de %s à la fin\n\nNous attendons votre réponse dans RoboFab avant le jour %d. Après, nous louons chez un concurrent (il a des robots plus moches, mais il répond).\n\nLe service achats de %s" % [
			order.pitch, order.units, job.name, order.min_quality, order.days_total, Money.format(order.pay_cents),
			Money.format(order.bonus_cents), order.expires_day + 1, order.client]
	var address: String = "achats@%s.com" % order.client.to_lower().validate_filename().replace(" ", "-")
	company.mailbox.add(MailMessage.new(order.client, address, "Commande de flotte : %d robots « %s »" % [order.units, job.name],
			body, day))


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var raw: Array[Dictionary] = []
	for order: FleetOrder in orders:
		raw.append(order.to_dict())
	return {"orders": raw, "rng": rng.to_dict(), "next_id": next_id, "next_offer_day": next_offer_day,
			"done_total": done_total, "failed_total": failed_total, "earned_total_cents": earned_total_cents}


func load_dict(data: Dictionary) -> void:
	orders.clear()
	for raw: Dictionary in SaveRead.dicts(data, "orders"):
		orders.append(FleetOrder.from_dict(raw))
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	next_id = SaveRead.int_of(data, "next_id", orders.size() + 1)
	next_offer_day = SaveRead.int_of(data, "next_offer_day", -1)
	done_total = SaveRead.int_of(data, "done_total")
	failed_total = SaveRead.int_of(data, "failed_total")
	earned_total_cents = SaveRead.int_of(data, "earned_total_cents")
