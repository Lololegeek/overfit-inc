class_name RetailOrders
extends RefCounted
## Commandes de revendeurs : dès qu'un gadget se vend, une enseigne propose
## régulièrement d'en prendre un gros lot au prix de gros, à livrer avant une
## date. Une fois acceptée, la commande part toute seule dès que le stock du
## gadget suffit (avant les ventes du jour). Pas livrée à temps : pénalité.
## C'est là qu'il faut anticiper les lots de l'usine (plusieurs jours de délai).

const RNG_SALT: int = 0x7E7A1
const FIRST_OFFER_DELAY: int = 2

var orders: Array[RetailOrder] = []
var rng: RngService
var next_id: int = 1
var next_offer_day: int = -1
var done_total: int = 0
var failed_total: int = 0
var earned_total_cents: int = 0


static func create(seed_value: int) -> RetailOrders:
	var retail: RetailOrders = RetailOrders.new()
	retail.rng = RngService.new(seed_value ^ RNG_SALT)
	return retail


func offers() -> Array[RetailOrder]:
	var result: Array[RetailOrder] = []
	for order: RetailOrder in orders:
		if not order.accepted:
			result.append(order)
	return result


func active() -> Array[RetailOrder]:
	var result: Array[RetailOrder] = []
	for order: RetailOrder in orders:
		if order.accepted:
			result.append(order)
	return result


func find(order_id: int) -> RetailOrder:
	for order: RetailOrder in orders:
		if order.id == order_id:
			return order
	return null


## Exemplaires d'un gadget promis à des revendeurs (pas encore livrés).
func promised(gadget_id: int) -> int:
	var total: int = 0
	for order: RetailOrder in active():
		if order.gadget_id == gadget_id:
			total += order.units
	return total


func accept(order_id: int) -> String:
	var order: RetailOrder = find(order_id)
	if order == null or order.accepted:
		return "Cette offre n'est plus disponible."
	order.accepted = true
	return ""


func decline(order_id: int) -> String:
	var order: RetailOrder = find(order_id)
	if order == null or order.accepted:
		return "Cette offre n'est plus disponible."
	orders.erase(order)
	return ""


## Livre ce qui peut l'être (le stock vient d'arriver de l'usine), fait
## échouer les retards, expirer les offres et en propose une nouvelle.
func end_day(company: Company, store: ConsumerStore, day: int, tick: int, report: DayReport) -> void:
	var settings: RetailSettings = company.data.consumer.gadgets.retail
	for order: RetailOrder in active():
		var gadget: Gadget = store.find_gadget(order.gadget_id)
		if gadget != null and gadget.stock >= order.units:
			_deliver(company, order, gadget, tick, report)
		elif day + 1 > order.due_day:
			_fail(company, order, gadget, tick, report)
	for order: RetailOrder in offers():
		if day + 1 > order.expires_day:
			orders.erase(order)
	var candidates: Array[Gadget] = []
	for gadget: Gadget in store.gadgets:
		if gadget.on_sale and gadget.sold_total > 0:
			candidates.append(gadget)
	if candidates.is_empty():
		return
	if next_offer_day < 0:
		next_offer_day = day + FIRST_OFFER_DELAY
	if day + 1 >= next_offer_day and offers().is_empty() and active().size() < settings.max_active:
		var order: RetailOrder = _new_offer(company, candidates[rng.next_int_range(0, candidates.size() - 1)], day + 1)
		orders.append(order)
		next_offer_day = day + 1 + settings.every_days
		var gadget: Gadget = store.find_gadget(order.gadget_id)
		report.lines.append("Bidule : %s veut %d %s au prix de gros (%s), livrés avant le jour %d. Réponse dans Bidule." % [
				order.client, order.units, gadget.name, Money.format(order.total_cents()), order.due_day + 1])


func _deliver(company: Company, order: RetailOrder, gadget: Gadget, tick: int, report: DayReport) -> void:
	orders.erase(order)
	gadget.stock -= order.units
	gadget.sold_total += order.units
	var amount: int = order.total_cents()
	gadget.earned_cents += amount
	done_total += 1
	earned_total_cents += amount
	company.ledger.credit(amount, &"consumer", "Lot de %d %s livré à %s" % [order.units, gadget.name, order.client], tick)
	report.add_income(amount, "Lot de %d %s livré à %s : %s" % [order.units, gadget.name, order.client, Money.format_signed(amount)])
	report.reputation_delta += company.reputation.change(company.data.consumer.gadgets.retail.done_reputation)


func _fail(company: Company, order: RetailOrder, gadget: Gadget, tick: int, report: DayReport) -> void:
	orders.erase(order)
	failed_total += 1
	var settings: RetailSettings = company.data.consumer.gadgets.retail
	var penalty: int = roundi(order.total_cents() * settings.penalty_share)
	if penalty > 0:
		company.ledger.debit(penalty, &"consumer", "Pénalité de retard, lot pour %s" % order.client, tick)
		report.expenses_cents += penalty
	report.reputation_delta += company.reputation.change(settings.failed_reputation)
	report.lines.append("Bidule : le lot de %d %s pour %s n'est pas parti à temps. Pénalité : %s, et un avis une étoile." % [
			order.units, gadget.name if gadget != null else "gadgets", order.client, Money.format(penalty)])


func _new_offer(company: Company, gadget: Gadget, day: int) -> RetailOrder:
	var gadgets: GadgetSettings = company.data.consumer.gadgets
	var settings: RetailSettings = gadgets.retail
	var order: RetailOrder = RetailOrder.new()
	order.id = next_id
	next_id += 1
	order.client = Provider.pick_line(settings.clients, rng) if not settings.clients.is_empty() else "Une enseigne"
	order.gadget_id = gadget.id
	var daily: float = maxf(gadget.last_demand, settings.min_daily)
	order.units = clampi(roundi(daily * settings.demand_days / 10.0) * 10, 10, settings.max_units)
	var floor_cents: int = roundi(ConsumerMarket.unit_cost_cents(gadgets, gadget.form_id, gadget.options) * settings.min_margin)
	order.unit_cents = maxi(floor_cents, roundi(gadget.price_cents * settings.wholesale_share))
	order.due_day = day + rng.next_int_range(settings.min_days, settings.max_days)
	order.expires_day = day + settings.offer_days
	order.pitch = Provider.pick_line(settings.pitches, rng).replace("{client}", order.client) \
			.replace("{count}", str(order.units)).replace("{gadget}", gadget.name)
	return order


func to_dict() -> Dictionary:
	var raw: Array[Dictionary] = []
	for order: RetailOrder in orders:
		raw.append(order.to_dict())
	return {"orders": raw, "rng": rng.to_dict(), "next_id": next_id, "next_offer_day": next_offer_day,
			"done_total": done_total, "failed_total": failed_total, "earned_total_cents": earned_total_cents}


func load_dict(data: Dictionary) -> void:
	orders.clear()
	for raw: Dictionary in SaveRead.dicts(data, "orders"):
		orders.append(RetailOrder.from_dict(raw))
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	next_id = SaveRead.int_of(data, "next_id", orders.size() + 1)
	next_offer_day = SaveRead.int_of(data, "next_offer_day", -1)
	done_total = SaveRead.int_of(data, "done_total")
	failed_total = SaveRead.int_of(data, "failed_total")
	earned_total_cents = SaveRead.int_of(data, "earned_total_cents")
