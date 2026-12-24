extends GutTest
## Commandes de flotte : offre qui arrive avec la première gamme, acceptation
## (assez de robots, cerveau assez bon), paie du jour, prime de fin, échec
## quand les robots manquent, et sauvegarde.

const GOOD: StringName = &"gemmo_2_2b"

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 41)
	_company.goals.enabled = false
	_company.ledger.credit(1_000_000_00, &"test", "test", 0)


func _line(units: int) -> RobotLine:
	assert_eq(_company.robots.design(_company, "Robert", &"aspi", &"menage", GOOD, &"q4"), "")
	var line: RobotLine = _company.robots.lines[-1]
	line.units = units
	return line


func _first_offer() -> FleetOrder:
	for day: int in 4:
		_company.robots.end_day(_company, day, 0, DayReport.new())
	var offers: Array[FleetOrder] = _company.robots.fleet.offers()
	assert_eq(offers.size(), 1, "une offre arrive peu après la première gamme")
	return offers[0] if not offers.is_empty() else null


func test_catalog_has_fleet_settings() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_false(_data.robots.fleet.clients.is_empty())
	assert_false(_data.robots.fleet.pitches.is_empty())


func test_no_offer_without_robots() -> void:
	for day: int in 10:
		_company.robots.end_day(_company, day, 0, DayReport.new())
	assert_eq(_company.robots.fleet.orders.size(), 0)


func test_an_offer_arrives_by_mail_and_scales_with_the_tier() -> void:
	_line(0)
	var unread: int = _company.mailbox.unread_count()
	var order: FleetOrder = _first_offer()
	assert_eq(_company.mailbox.unread_count(), unread + 1, "le premier client écrit")
	assert_has(_data.robots.find_chassis(&"aspi").jobs, order.job_id, "un métier que la gamme sait faire")
	var small: int = order.units
	_company.tier.index = 4
	_company.robots.fleet.orders.clear()
	_company.robots.fleet.next_offer_day = 0
	_company.robots.end_day(_company, 5, 0, DayReport.new())
	assert_gt(_company.robots.fleet.offers()[0].units, small, "plus gros au palier Hyperscaler")
	assert_eq(_company.mailbox.unread_count(), unread + 1, "les offres suivantes passent par le bilan, pas par mail")


func test_accepting_needs_enough_robots_and_a_good_brain() -> void:
	var line: RobotLine = _line(1)
	var order: FleetOrder = _first_offer()
	assert_string_contains(_company.robots.fleet.accept(_company, order.id, line.id), "libre")
	line.units = order.units
	order.min_quality = 99.0
	assert_string_contains(_company.robots.fleet.accept(_company, order.id, line.id), "trop juste")
	order.min_quality = 1.0
	assert_eq(_company.robots.fleet.accept(_company, order.id, line.id), "")
	assert_false(order.is_offer())
	assert_eq(_company.robots.market_units(line), 0, "les robots loués quittent le marché libre")


func test_a_finished_order_pays_every_day_then_a_bonus() -> void:
	var line: RobotLine = _line(40)
	var order: FleetOrder = _first_offer()
	order.min_quality = 1.0
	assert_eq(_company.robots.fleet.accept(_company, order.id, line.id), "")
	var reputation: float = _company.reputation.value()
	var before: int = _company.ledger.balance_cents()
	for day: int in order.days_total:
		_company.robots.fleet.end_day(_company, 10 + day, 0, DayReport.new())
	assert_eq(_company.robots.fleet.done_total, 1)
	assert_null(_company.robots.fleet.find(order.id))
	assert_gt(_company.ledger.balance_cents() - before, order.bonus_cents, "paie du jour et prime")
	assert_gt(_company.reputation.value(), reputation)


func test_missing_robots_end_the_order_with_a_penalty() -> void:
	var line: RobotLine = _line(40)
	var order: FleetOrder = _first_offer()
	order.min_quality = 1.0
	assert_eq(_company.robots.fleet.accept(_company, order.id, line.id), "")
	line.units = 0
	var before: int = _company.ledger.balance_cents()
	for day: int in _data.robots.fleet.max_strikes:
		_company.robots.fleet.end_day(_company, 10 + day, 0, DayReport.new())
	assert_eq(_company.robots.fleet.failed_total, 1)
	assert_eq(before - _company.ledger.balance_cents(), order.bonus_cents / 2)


func test_unanswered_offers_expire() -> void:
	_line(0)
	var order: FleetOrder = _first_offer()
	for day: int in 10:
		_company.robots.fleet.end_day(_company, order.expires_day + day, 0, DayReport.new())
	assert_null(_company.robots.fleet.find(order.id))


func test_orders_survive_a_save_and_old_saves_load() -> void:
	var line: RobotLine = _line(40)
	var order: FleetOrder = _first_offer()
	order.min_quality = 1.0
	_company.robots.fleet.accept(_company, order.id, line.id)
	var copy: Company = Company.create(_data, 41)
	copy.robots.load_dict(_company.robots.to_dict())
	assert_eq(copy.robots.fleet.active().size(), 1)
	assert_eq(copy.robots.fleet.active()[0].line_id, line.id)
	var old: Dictionary = _company.robots.to_dict()
	old.erase("fleet")
	var from_old: Company = Company.create(_data, 41)
	from_old.robots.load_dict(old)
	assert_eq(from_old.robots.fleet.orders.size(), 0, "une ancienne sauvegarde n'a pas de commande")


func test_offers_stay_within_reach_of_the_robots_brains() -> void:
	var line: RobotLine = _line(0)
	var reach: float = _company.robots.quality_of(_company, line) + FleetOrders.REACH
	for round: int in 12:
		_company.robots.fleet.orders.clear()
		_company.robots.fleet.next_offer_day = 0
		_company.robots.end_day(_company, round, 0, DayReport.new())
		var order: FleetOrder = _company.robots.fleet.offers()[0]
		assert_lte(order.min_quality, reach, "%s demande un cerveau hors de portée" % order.job_id)
