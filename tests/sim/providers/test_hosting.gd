extends GutTest
## Location de serveurs : catalogue des hébergeurs, signature, pannes, loyers.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 4242)
	_company.ledger.credit(1_000_000_00, &"test", "Mécène", 0)


func test_two_providers_with_offers() -> void:
	assert_eq(_data.providers.size(), 2)
	var nimbus: Provider = _data.providers.find(&"nimbus")
	var alibubba: Provider = _data.providers.find(&"alibubba_cloud")
	assert_true(nimbus.refunds_outages)
	assert_false(alibubba.refunds_outages)
	assert_gt(alibubba.outage_chance_per_day, nimbus.outage_chance_per_day)
	assert_gt(alibubba.outage_lines.size(), 5, "Il faut beaucoup d'excuses.")
	assert_gt(alibubba.support_lines.size(), 5)


func test_misleading_offer_delivers_other_hardware() -> void:
	var dragon: ServerOffer = _data.providers.find(&"alibubba_cloud").find_offer(&"alibubba_dragon")
	assert_true(dragon.is_misleading())
	assert_ne(dragon.advertised_label(), dragon.delivered_label())
	var honest: ServerOffer = _data.providers.find(&"nimbus").find_offer(&"nimbus_4090")
	assert_false(honest.is_misleading())


func test_renting_adds_the_delivered_machine_and_pays_setup() -> void:
	var offer: ServerOffer = _data.providers.find(&"alibubba_cloud").find_offer(&"alibubba_dragon")
	var balance: int = _company.ledger.balance_cents()
	assert_eq(_company.rent_server(&"alibubba_dragon", 0, 10), "")
	assert_eq(_company.rentals().size(), 1)
	var machine: Deployment = _company.rentals()[0]
	assert_eq(machine.gpu.id, offer.gpu.id)
	assert_eq(machine.gpu_count, offer.gpu_count)
	assert_false(machine.rental.location_text.is_empty())
	assert_eq(_company.ledger.balance_cents(), balance - offer.setup_fee_cents)
	assert_eq(machine.electricity_cents_per_day(_data.economy.electricity_eur_per_kwh), 0, "L'électricité est comprise.")


func test_rent_is_charged_every_evening() -> void:
	_company.rent_server(&"nimbus_4090", 0, 0)
	var offer: ServerOffer = _data.providers.find(&"nimbus").find_offer(&"nimbus_4090")
	assert_true(_company.daily_costs_cents() >= offer.price_per_day_cents)
	var report: DayReport = _company.end_day(0, 1440)
	assert_true(report.expenses_cents >= offer.price_per_day_cents)


func test_unknown_offer_and_poor_company_are_refused() -> void:
	assert_ne(_company.rent_server(&"serveur_imaginaire", 0, 0), "")
	var poor: Company = Company.create(_data, 1)
	poor.ledger.debit(poor.ledger.balance_cents(), &"test", "Tout dépensé", 0)
	assert_ne(poor.rent_server(&"alibubba_h110", 0, 0), "")
	assert_eq(poor.rentals().size(), 0)


func test_release_refuses_while_a_contract_runs_then_works_after_moving_it() -> void:
	_company.rent_server(&"nimbus_4090", 0, 0)
	var rented: Deployment = _company.rentals()[0]
	assert_eq(_company.deploy(rented.id, &"qwan_2_5_7b", &"q4"), "")
	_company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var contract: Contract = ContractGenerator.generate(_data.clients.find(&"student"), 900, 0, RngService.new(3))
	_company._contracts.append(contract)
	assert_eq(_company.accept(contract.id, rented.id), "")
	assert_ne(_company.release_server(rented.id), "")
	assert_eq(_company.move_contract(contract.id, Company.HOME_DEPLOYMENT), "")
	assert_eq(_company.find_contract(contract.id).deployment_id, Company.HOME_DEPLOYMENT)
	assert_eq(_company.release_server(rented.id), "")
	assert_eq(_company.rentals().size(), 0)
	assert_ne(_company.release_server(Company.HOME_DEPLOYMENT), "", "On ne rend pas le PC du garage.")


func test_alibubba_breaks_down_and_explains_itself() -> void:
	_company.rent_server(&"alibubba_discovery", 0, 0)
	var outages: int = 0
	var lines: Array[String] = []
	for day: int in 60:
		var report: DayReport = _company.end_day(day, (day + 1) * 1440)
		outages += report.outages
		lines.append_array(report.lines)
	assert_gt(outages, 0, "Alibubba tombe en panne, c'est sa spécialité.")
	assert_true(lines.any(func(line: String) -> bool: return line.begins_with("Panne chez")))
	assert_eq(_company.rentals()[0].rental.outages, outages)


func test_a_machine_that_is_down_fails_its_sla() -> void:
	_company.rent_server(&"nimbus_4090", 0, 0)
	var rented: Deployment = _company.rentals()[0]
	_company.deploy(rented.id, &"qwan_2_5_7b", &"q4")
	var contract: Contract = ContractGenerator.generate(_data.clients.find(&"student"), 901, 0, RngService.new(3))
	rented.down_reason = "Le serveur est parti en vacances."
	var result: SlaResult = SlaCheck.evaluate(contract, rented, 1, _data)
	assert_false(result.ok)
	assert_string_contains(result.summary(), "panne")


func test_same_seed_same_hosting_story() -> void:
	var first: Array[String] = _story(77)
	var second: Array[String] = _story(77)
	assert_eq(first, second)


func _story(seed_value: int) -> Array[String]:
	var company: Company = Company.create(_data, seed_value)
	company.ledger.credit(1_000_000_00, &"test", "Mécène", 0)
	company.rent_server(&"alibubba_baozi", 0, 0)
	var lines: Array[String] = [company.rentals()[0].rental.location_text]
	for day: int in 20:
		lines.append_array(company.end_day(day, (day + 1) * 1440).lines)
	return lines
