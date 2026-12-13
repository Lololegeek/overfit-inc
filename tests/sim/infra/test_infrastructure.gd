extends GutTest
## Matériel possédé : lieux, serveurs achetés, électricité au PUE, entretien,
## pannes, revente et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 77)
	_company.goals.enabled = false


func _rich(tier_index: int) -> void:
	_company.ledger.credit(50_000_000_00, &"test", "Héritage", 0)
	_company.tier.index = tier_index


func test_data_loads_sites_from_the_garage_to_the_lake() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_eq(_data.infra.home_site().id, &"garage")
	assert_gte(_data.infra.sites.size(), 4)


func test_the_garage_is_owned_and_holds_the_home_pc() -> void:
	assert_true(_company.infra.owns(&"garage"))
	assert_eq(_company.find_deployment(Company.HOME_DEPLOYMENT).site_id, &"garage")
	assert_eq(_company.site_used(&"garage"), 1)
	assert_true(_company.bought_servers().is_empty())


func test_building_a_server_costs_gpus_and_chassis() -> void:
	var gpu: GpuSpec = _data.gpus.find(&"rtx_4090")
	var before: int = _company.ledger.balance_cents()
	_rich(0)
	var price: int = _company.server_price_cents(gpu, 1, 0)
	assert_eq(price, gpu.price_eur * 100 + _data.infra.chassis_cents)
	var error: String = _company.build_server(&"garage", &"rtx_4090", 1, 0, 0)
	assert_eq(error, "")
	assert_eq(_company.bought_servers().size(), 1)
	var server: Deployment = _company.bought_servers()[0]
	assert_true(server.is_bought())
	assert_false(server.is_rented())
	assert_eq(_company.stats.servers_built, 1)
	assert_eq(_company.ledger.balance_cents(), before + 50_000_000_00 - price)
	assert_eq(_company.deploy(server.id, &"qwan_2_5_7b", &"q4"), "")


func test_the_garage_is_full_after_one_more_server() -> void:
	_rich(0)
	assert_eq(_company.build_server(&"garage", &"radeom_rx_6600", 1, 0, 0), "")
	assert_ne(_company.build_server(&"garage", &"radeom_rx_6600", 1, 0, 0), "", "Deux places : le PC et un serveur.")


func test_expensive_gpus_and_sites_wait_for_their_tier() -> void:
	_company.ledger.credit(50_000_000_00, &"test", "Héritage", 0)
	assert_ne(_company.build_server(&"garage", &"h110", 1, 0, 0), "")
	assert_ne(_company.buy_site(&"warehouse", 0), "")
	assert_ne(_company.build_server(&"garage", &"radeom_rx_6600", 9, 0, 0), "", "Huit GPU au plus.")


func test_a_poor_company_cannot_buy_a_bunker() -> void:
	_company.tier.index = 4
	assert_ne(_company.buy_site(&"bunker", 0), "")
	assert_false(_company.infra.owns(&"bunker"))


func test_buying_a_site_opens_its_slots_and_charges_upkeep() -> void:
	_rich(4)
	var site: SiteDef = _data.infra.find_site(&"warehouse")
	assert_eq(_company.buy_site(&"warehouse", 0), "")
	assert_true(_company.infra.owns(&"warehouse"))
	assert_ne(_company.buy_site(&"warehouse", 0), "", "Pas deux fois.")
	for i: int in 4:
		assert_eq(_company.build_server(&"warehouse", &"h110", 8, 0, 0), "")
	var before: int = _company.ledger.balance_cents()
	var report: DayReport = _company.end_day(0, 1440)
	var upkeep_paid: bool = false
	for line: String in report.lines:
		upkeep_paid = upkeep_paid or line.begins_with("Entretien %s" % site.name)
	assert_true(upkeep_paid)
	assert_lt(_company.ledger.balance_cents(), before)


func test_electricity_follows_the_site_pue() -> void:
	_rich(4)
	_company.buy_site(&"laundromat", 0)
	_company.build_server(&"laundromat", &"rtx_4090", 2, 0, 0)
	var server: Deployment = _company.bought_servers()[0]
	var base: int = server.electricity_cents_per_day(_data.economy.electricity_eur_per_kwh)
	assert_almost_eq(_company.site_pue(server), _data.infra.find_site(&"laundromat").pue, 0.0001)
	assert_gt(roundi(base * _company.site_pue(server)), base)


func test_selling_returns_part_of_the_price() -> void:
	_rich(0)
	_company.build_server(&"garage", &"rtx_4090", 1, 0, 0)
	var server: Deployment = _company.bought_servers()[0]
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.sell_server(server.id, 0), "")
	assert_eq(_company.ledger.balance_cents(), before + roundi(server.purchase_cents * _data.infra.resale_ratio))
	assert_null(_company.find_deployment(server.id))
	assert_ne(_company.sell_server(Company.HOME_DEPLOYMENT, 0), "", "On ne vend pas le PC du garage.")


func test_shaky_hardware_breaks_and_costs_repairs() -> void:
	_rich(0)
	_company.build_server(&"garage", &"super_dragon_turbo", 8, 0, 0)
	var failures: int = 0
	for day: int in 15:
		var report: DayReport = _company.end_day(day, (day + 1) * 1440)
		for line: String in report.lines:
			if line.begins_with("Réparation"):
				failures += 1
	assert_gt(failures, 0, "Le Super Dragon Turbo tient sa réputation.")


func test_owned_hardware_survives_a_save() -> void:
	_rich(4)
	_company.buy_site(&"bunker", 0)
	_company.build_server(&"bunker", &"h110", 4, 0, 0)
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_true(restored.infra.owns(&"bunker"))
	assert_eq(restored.bought_servers().size(), 1)
	var server: Deployment = restored.bought_servers()[0]
	assert_eq(server.site_id, &"bunker")
	assert_eq(server.purchase_cents, _company.bought_servers()[0].purchase_cents)
	assert_eq(restored.infra.next_server_number, _company.infra.next_server_number)
	assert_eq(restored.find_deployment(Company.HOME_DEPLOYMENT).site_id, &"garage")
