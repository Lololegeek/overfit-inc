class_name WorkshopDesk
extends RefCounted
## Guichet entre l'entreprise et son atelier : commander un kit, livrer ou
## annuler un montage, confier la suite au stagiaire. Chaque action renvoie
## l'erreur à afficher, ou "".


## Commande les pièces d'une machine pour un lieu ; il restera à la monter.
static func order_machine(company: Company, site_id: StringName, gpu_id: StringName, count: int, form: StringName,
		picks: Dictionary[StringName, StringName], day: int, tick: int) -> String:
	var workshop: Workshop = company.workshop
	var refusal: String = company.server_refusal(site_id, gpu_id, count)
	if not refusal.is_empty():
		return refusal
	if workshop.is_full():
		return "L'établi déborde : %d montages en attente. Finissez-en un." % workshop.settings.max_orders
	if not BuildPlanner.can_use(workshop.settings, form, count):
		return "Pas assez de place là-dedans pour %d cartes." % count
	var gpu: GpuSpec = company.data.gpus.find(gpu_id)
	var plan: BlueprintDef = workshop.settings.blueprint(form)
	var issue: String = BuildPlanner.problem(workshop.settings, plan, gpu, count, picks)
	if not issue.is_empty():
		return issue
	var price: int = machine_price_cents(company, gpu, count, picks, day)
	if not company.ledger.can_afford(price):
		return "Pas assez d'argent : il faut %s." % Money.format(price)
	var order: WorkOrder = workshop.open_order(plan, picks, gpu, count)
	order.site_id = site_id
	order.price_cents = price
	order.title = "%s · %d × %s" % [plan.name, count, gpu.name]
	company.ledger.debit(price, &"infra", "Pièces : %s" % order.title, tick)
	company.stats.invested_cents += price
	return ""


static func machine_price_cents(company: Company, gpu: GpuSpec, count: int, picks: Dictionary[StringName, StringName], day: int) -> int:
	var cards: int = roundi(gpu.price_eur * EconomySettings.CENTS_PER_EURO * count * company.events.multiplier(&"rent_multiplier", day))
	return cards + BuildPlanner.price_cents(company.workshop.settings, picks)


## Commande le kit du prototype d'une gamme de robots.
static func order_prototype(company: Company, line_id: int, picks: Dictionary[StringName, StringName], tick: int) -> String:
	var workshop: Workshop = company.workshop
	var line: RobotLine = company.robots.find(line_id)
	var chassis: RobotChassis = company.data.robots.find_chassis(line.chassis_id) if line != null else null
	if chassis == null:
		return "Gamme inconnue."
	if company.is_bankrupt():
		return "Une entreprise en faillite ne fabrique plus rien, même pas des excuses."
	if line.prototype:
		return "Le prototype est déjà monté : la chaîne sait le copier."
	if workshop.order_for_line(line_id) != null:
		return "Les pièces de ce prototype vous attendent déjà sur l'établi."
	if workshop.is_full():
		return "L'établi déborde : %d montages en attente. Finissez-en un." % workshop.settings.max_orders
	var plan: BlueprintDef = workshop.settings.blueprint_for_look(chassis.look)
	if plan == null:
		return "Personne ne retrouve le plan de %s." % chassis.name
	var issue: String = BuildPlanner.problem(workshop.settings, plan, null, 0, picks)
	if not issue.is_empty():
		return issue
	var price: int = prototype_price_cents(company, chassis, picks)
	if not company.sandbox and not company.ledger.can_afford(price):
		return "Pas assez d'argent : il faut %s." % Money.format(price)
	var order: WorkOrder = workshop.open_order(plan, picks)
	order.kind = WorkOrder.KIND_ROBOT
	order.line_id = line_id
	order.price_cents = price
	order.title = "Prototype « %s » · %s" % [line.name, chassis.name]
	company.ledger.debit(price, &"robots", "Kit : %s" % order.title, tick)
	return ""


static func prototype_price_cents(company: Company, chassis: RobotChassis, picks: Dictionary[StringName, StringName]) -> int:
	return maxi(0, chassis.price_cents + BuildPlanner.price_cents(company.workshop.settings, picks))


## Livre un montage fini : la machine rejoint son lieu, le robot sa gamme.
static func deliver(company: Company, order_id: int) -> String:
	var workshop: Workshop = company.workshop
	var order: WorkOrder = workshop.find(order_id)
	if order == null:
		return "Ce montage n'est plus sur l'établi."
	if not order.can_deliver():
		return "Pas si vite : il reste des choses à monter."
	if order.kind == WorkOrder.KIND_ROBOT:
		var line: RobotLine = company.robots.find(order.line_id)
		if line != null:
			line.prototype = true
			line.care = order.fail_factor()
			line.units += 1
			company.robots.built_total += 1
	else:
		company.add_server(order.site_id, order.gpu, order.gpu_count, order.price_cents, order.fail_factor())
	workshop.close(order, true)
	return ""


## Renvoie les pièces : une partie du prix est rendue.
static func cancel(company: Company, order_id: int, tick: int) -> String:
	var workshop: Workshop = company.workshop
	var order: WorkOrder = workshop.find(order_id)
	if order == null:
		return "Ce montage n'est plus sur l'établi."
	var refund: int = roundi(order.price_cents * workshop.settings.cancel_ratio)
	if refund > 0:
		var robot: bool = order.kind == WorkOrder.KIND_ROBOT
		company.ledger.credit(refund, &"robots" if robot else &"infra", "Pièces renvoyées : %s" % order.title, tick)
		if not robot:
			company.stats.invested_cents = maxi(0, company.stats.invested_cents - refund)
	workshop.close(order, false)
	return ""


## Le stagiaire monte la machine tout de suite, avec les pièces standard.
static func delegate(company: Company, site_id: StringName, gpu_id: StringName, count: int, day: int, tick: int) -> String:
	var gpu: GpuSpec = company.data.gpus.find(gpu_id)
	if gpu == null:
		return "GPU inconnu."
	var form: StringName = BuildPlanner.default_form(gpu, count)
	if not company.workshop.can_delegate(form) and not company.sandbox:
		return "Le stagiaire n'a jamais vu faire : montez d'abord vous-même un « %s »." % company.workshop.settings.blueprint(form).name
	var fee: int = company.workshop.settings.delegate_fee_cents
	if not company.ledger.can_afford(company.server_price_cents(gpu, count, day) + fee):
		return "Pas assez d'argent : il faut %s." % Money.format(company.server_price_cents(gpu, count, day) + fee)
	var error: String = company.build_server(site_id, gpu_id, count, day, tick)
	if not error.is_empty():
		return error
	company.deployments()[-1].fail_factor = company.workshop.settings.delegate_fail
	company.ledger.debit(fee, &"infra", "Le stagiaire monte %s" % company.deployments()[-1].name, tick)
	return ""


## Lance la chaîne : elle copie le prototype, encore faut-il qu'il existe.
static func build_robots(company: Company, line_id: int, count: int, day: int, tick: int) -> String:
	var line: RobotLine = company.robots.find(line_id)
	if line != null and not line.prototype and not company.sandbox:
		return "La chaîne n'a rien à copier : montez d'abord le prototype de « %s » à l'établi." % line.name
	return company.robots.build(company, line_id, count, day, tick)
