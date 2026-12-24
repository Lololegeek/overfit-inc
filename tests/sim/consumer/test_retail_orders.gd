extends GutTest
## Commandes de revendeurs : offre dès qu'un gadget se vend, livraison
## automatique quand le stock suffit (avant les ventes du jour), pénalité en
## retard, sauvegarde.

const MODEL: StringName = &"qwan_2_5_7b"
const QUANT: StringName = &"q4"

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 41)
	_company.goals.enabled = false
	_company.tier.index = 1
	_company.ledger.credit(500_000_00, &"test", "test", 0)
	assert_eq(_company.deploy(Company.HOME_DEPLOYMENT, MODEL, QUANT), "")


func _gadget() -> Gadget:
	var price: int = _data.consumer.assistants.default_price_cents
	assert_eq(AssistantDesk.launch(_company, "Brioche", &"pote", [&"agenda"], Company.HOME_DEPLOYMENT, price, 0), "")
	var assistant: ConsumerAssistant = _company.store.assistants[-1]
	var steps: Array[int] = GadgetDesk.price_steps_cents(_data.consumer.gadgets, &"breloque", [&"oled"])
	assert_eq(GadgetDesk.design(_company, "Bribri", &"breloque", [&"oled"], assistant.id, steps[3], 0), "")
	return _company.store.gadgets[-1]


func _offer(gadget: Gadget) -> RetailOrder:
	gadget.sold_total = 10
	for day: int in 4:
		_company.store.retail.end_day(_company, _company.store, day, 0, DayReport.new())
	var offers: Array[RetailOrder] = _company.store.retail.offers()
	assert_eq(offers.size(), 1, "une enseigne propose un lot")
	return offers[0] if not offers.is_empty() else null


func test_catalog_has_retail_settings() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_false(_data.consumer.gadgets.retail.clients.is_empty())


func test_no_offer_before_a_first_sale() -> void:
	_gadget()
	for day: int in 10:
		_company.store.retail.end_day(_company, _company.store, day, 0, DayReport.new())
	assert_eq(_company.store.retail.orders.size(), 0)


func test_wholesale_price_stays_above_the_factory_cost() -> void:
	var gadget: Gadget = _gadget()
	var order: RetailOrder = _offer(gadget)
	var cost: int = ConsumerMarket.unit_cost_cents(_data.consumer.gadgets, gadget.form_id, gadget.options)
	assert_gt(order.unit_cents, cost)
	assert_lt(order.unit_cents, gadget.price_cents, "prix de gros sous le prix public")
	assert_gte(order.units, 10)


func test_an_accepted_lot_ships_as_soon_as_the_stock_is_there() -> void:
	var gadget: Gadget = _gadget()
	var order: RetailOrder = _offer(gadget)
	assert_eq(_company.store.retail.accept(order.id), "")
	gadget.stock = order.units - 1
	_company.store.retail.end_day(_company, _company.store, 5, 0, DayReport.new())
	assert_true(order.accepted and _company.store.retail.find(order.id) != null, "pas assez de stock : on attend")
	gadget.stock = order.units + 3
	var before: int = _company.ledger.balance_cents()
	_company.store.retail.end_day(_company, _company.store, 6, 0, DayReport.new())
	assert_null(_company.store.retail.find(order.id))
	assert_eq(gadget.stock, 3)
	assert_eq(_company.ledger.balance_cents() - before, order.total_cents())


func test_a_late_lot_costs_a_penalty() -> void:
	var gadget: Gadget = _gadget()
	var order: RetailOrder = _offer(gadget)
	_company.store.retail.accept(order.id)
	gadget.stock = 0
	var before: int = _company.ledger.balance_cents()
	_company.store.retail.end_day(_company, _company.store, order.due_day, 0, DayReport.new())
	assert_eq(_company.store.retail.failed_total, 1)
	assert_gt(before - _company.ledger.balance_cents(), 0)


func test_lots_ship_before_the_daily_sales() -> void:
	var gadget: Gadget = _gadget()
	var order: RetailOrder = _offer(gadget)
	_company.store.retail.accept(order.id)
	gadget.stock = order.units
	GadgetDesk.end_day(_company, _company.store, 6, 0, DayReport.new())
	assert_null(_company.store.retail.find(order.id), "le lot passe avant le public")


func test_retail_orders_survive_a_save_and_old_saves_load() -> void:
	var gadget: Gadget = _gadget()
	var order: RetailOrder = _offer(gadget)
	_company.store.retail.accept(order.id)
	var copy: Company = Company.create(_data, 41)
	copy.store.load_dict(_company.store.to_dict())
	assert_eq(copy.store.retail.active().size(), 1)
	var old: Dictionary = _company.store.to_dict()
	old.erase("retail")
	var from_old: Company = Company.create(_data, 41)
	from_old.store.load_dict(old)
	assert_eq(from_old.store.retail.orders.size(), 0)
