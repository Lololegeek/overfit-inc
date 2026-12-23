extends GutTest
## Boutiques bancales de la rue : prix débité, un achat par jour et par
## article, effets temporaires du labo et des pannes, sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 77)
	_company.goals.enabled = false


func test_street_data_is_valid() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	assert_gte(_data.street.shops.size(), 7)
	for shop: StreetShop in _data.street.shops:
		assert_false(shop.items.is_empty(), "%s n'a rien à vendre" % shop.id)


func test_buying_debits_the_price_and_tells_a_story() -> void:
	var before: int = _company.ledger.balance_cents()
	var item: StreetItem = _data.street.find_shop(&"kebab_prompt").find_item(&"menu_xxl")
	var outcome: StreetOutcome = _company.buy_street_item(&"kebab_prompt", &"menu_xxl", 0, 0)
	assert_eq(outcome.error, "")
	assert_false(outcome.text.is_empty())
	assert_lte(_company.ledger.balance_cents(), before - item.price_cents + 1)


func test_one_purchase_per_item_and_per_day() -> void:
	assert_eq(_company.buy_street_item(&"kebab_prompt", &"gpu_kebab", 3, 0).error, "")
	assert_ne(_company.buy_street_item(&"kebab_prompt", &"gpu_kebab", 3, 10).error, "")
	assert_eq(_company.buy_street_item(&"kebab_prompt", &"gpu_kebab", 4, 0).error, "")


func test_unknown_item_is_refused() -> void:
	assert_ne(_company.buy_street_item(&"kebab_prompt", &"caviar", 0, 0).error, "")
	assert_ne(_company.buy_street_item(&"nowhere", &"menu_xxl", 0, 0).error, "")


func test_cannot_buy_without_money() -> void:
	var balance: int = _company.ledger.balance_cents()
	_company.ledger.debit(balance, &"test", "vide", 0)
	assert_ne(_company.buy_street_item(&"kevin_gpu", &"rtx_falling", 0, 0).error, "")


func test_lab_speed_bonus_lasts_its_days() -> void:
	var market: StreetMarket = _company.street
	var item: StreetItem = _data.street.find_shop(&"kevin_gpu").find_item(&"rtx_falling")
	var base: float = _company.lab_speed_multiplier()
	var won: bool = false
	for day: int in 40:
		market.end_day(day)
		_company.ledger.credit(item.price_cents, &"test", "renfort", 0)
		if _company.buy_street_item(&"kevin_gpu", &"rtx_falling", day, 0).success:
			won = true
			assert_almost_eq(_company.lab_speed_multiplier(), base * (1.0 + item.value), 0.001)
			market.end_day(day + item.days + 1)
			assert_almost_eq(_company.lab_speed_multiplier(), base, 0.001)
			break
	assert_true(won, "Kévin finit toujours par livrer une carte.")


func test_outage_factor_goes_back_to_normal() -> void:
	var market: StreetMarket = _company.street
	for day: int in 40:
		market.end_day(day)
		if _company.buy_street_item(&"pressing", &"dry_clean", day, 0).success:
			assert_lt(market.outage_factor(), 1.0)
			market.end_day(day + 30)
			assert_eq(market.outage_factor(), 1.0)
			return
	fail_test("Le pressing devrait réussir au moins une fois.")


func test_save_and_load_keep_purchases() -> void:
	_company.buy_street_item(&"kebab_prompt", &"gpu_kebab", 2, 0)
	var copy: StreetMarket = StreetMarket.create(1)
	copy.load_dict(_company.street.to_dict())
	assert_false(copy.can_buy(&"kebab_prompt", &"gpu_kebab", 2))
	assert_true(copy.can_buy(&"kebab_prompt", &"gpu_kebab", 3))
	assert_eq(copy.purchases, 1)


func test_squat_raid_costs_reputation_instead_of_cash() -> void:
	var market: StreetMarket = _company.street
	var item: StreetItem = _data.street.find_shop(&"stealth_squat").find_item(&"stolen_gpu_mining")
	assert_eq(item.fail_effect, &"reputation")
	for day: int in 40:
		market.end_day(day)
		_company.ledger.credit(item.price_cents, &"test", "renfort", 0)
		var cash: int = _company.ledger.balance_cents()
		var reputation: float = _company.reputation.value()
		if not _company.buy_street_item(&"stealth_squat", &"stolen_gpu_mining", day, 0).success:
			assert_eq(_company.ledger.balance_cents(), cash - item.price_cents, "La descente ne rembourse rien")
			assert_lt(_company.reputation.value(), reputation, "La presse adore les descentes de police")
			return
	fail_test("La police finit toujours par passer.")


func test_team_treats_need_a_team_and_move_morale() -> void:
	assert_ne(_company.buy_street_item(&"kebab_prompt", &"team_platter", 2, 0).error, "", "Pas de plateau sans équipe.")
	_company.staff.add_special("Noa Softmax", &"intern", &"suspiciously_normal", 1000, 0)
	var item: StreetItem = _data.street.find_shop(&"kebab_prompt").find_item(&"team_platter")
	for day: int in 40:
		_company.street.end_day(day)
		_company.staff.morale.value = 50.0
		var outcome: StreetOutcome = _company.buy_street_item(&"kebab_prompt", &"team_platter", day, 0)
		assert_eq(outcome.error, "")
		var expected: float = 50.0 + (item.value if outcome.success else item.fail_value)
		assert_almost_eq(_company.staff.morale.value, expected, 0.001)
		if outcome.success:
			return
	fail_test("Le plateau kebab finit toujours par arriver.")


func test_robot_care_needs_robots_and_calms_them_for_a_while() -> void:
	var refused: StreetOutcome = _company.buy_street_item(&"kevin_gpu", &"robot_grease", 5, 100)
	assert_false(refused.error.is_empty(), "Pas de graisse sans robots.")
	var line: RobotLine = RobotLine.new()
	line.id = 1
	line.chassis_id = &"aspi"
	line.units = 3
	_company.robots.lines.append(line)
	_company.street.rng = RngService.new(1)
	_company.street.robot_factor_value = 1.0
	_company.street.robot_until_day = -1
	var item: StreetItem = _data.street.find_shop(&"alibubba_relay").find_item(&"robot_gps")
	item.fail_chance = 0.0
	_company.buy_street_item(&"alibubba_relay", &"robot_gps", 5, 100)
	item.fail_chance = 0.15
	assert_almost_eq(_company.street.robot_factor(), 0.4, 0.001)
	_company.street.end_day(16)
	assert_eq(_company.street.robot_factor(), 1.0, "L'effet s'arrête après 10 jours.")
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.street.robot_until_day, 15)
