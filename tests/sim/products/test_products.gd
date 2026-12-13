extends GutTest
## API au token et abonnements : données, lancement, demande selon le prix,
## quota, charge partagée avec les contrats, pannes, coups du sort et sauvegarde.

const SMALL_MODEL: StringName = &"lama_3_1_8b"
const QUANT: StringName = &"q4"

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 2024)
	_company.goals.enabled = false
	assert_eq(_company.deploy(Company.HOME_DEPLOYMENT, SMALL_MODEL, QUANT), "")


func _settings() -> ProductSettings:
	return _data.products


func test_data_loads() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_false(_settings().api.price_steps_cents.is_empty())
	assert_true(0 in _settings().api.quota_steps, "Le quota illimité est proposé.")
	assert_gt(_settings().events.size(), 0)


func test_launch_needs_a_model_and_the_tier() -> void:
	var bare: Company = Company.create(_data, 1)
	assert_ne(bare.products.launch(bare, Products.API, Company.HOME_DEPLOYMENT), "", "Pas d'API sans modèle chargé.")
	assert_eq(_company.products.launch(_company, Products.API, Company.HOME_DEPLOYMENT), "")
	assert_true(_company.products.api.online)
	_company.tier.index = 0
	if _settings().chat.min_tier > 0:
		assert_ne(_company.products.launch(_company, Products.CHAT, Company.HOME_DEPLOYMENT), "", "Le chatbot attend son palier.")
	_company.tier.index = _settings().chat.min_tier
	assert_eq(_company.products.launch(_company, Products.CHAT, Company.HOME_DEPLOYMENT), "")


func test_api_earns_money_per_token() -> void:
	_company.products.launch(_company, Products.API, Company.HOME_DEPLOYMENT)
	var api: ApiService = _company.products.api
	var before: int = _company.ledger.balance_cents()
	for day: int in 5:
		_company.end_day(day, day * 100)
	assert_gt(api.developers, 0.0)
	assert_gt(api.last_requests, 0)
	assert_true(api.last_ok, api.last_status)
	var expected: int = roundi(api.last_requests * _settings().api.tokens_per_request() / 1e6 * api.price_cents)
	assert_eq(api.last_revenue_cents, expected)
	assert_eq(api.revenue_history.size(), 5)
	assert_gt(_company.daily_revenue_cents(), 0)
	assert_ne(_company.ledger.balance_cents(), before)


func test_a_cheaper_api_attracts_more_developers() -> void:
	var cheap: Company = Company.create(_data, 7)
	var pricey: Company = Company.create(_data, 7)
	for company: Company in [cheap, pricey]:
		company.goals.enabled = false
		company.deploy(Company.HOME_DEPLOYMENT, SMALL_MODEL, QUANT)
		company.products.launch(company, Products.API, Company.HOME_DEPLOYMENT)
	cheap.products.set_api_price(_settings(), _settings().api.price_steps_cents[0])
	pricey.products.set_api_price(_settings(), _settings().api.price_steps_cents[-1])
	for day: int in 10:
		cheap.end_day(day, day)
		pricey.end_day(day, day)
	assert_gt(cheap.products.api.developers, pricey.products.api.developers * 2.0)


func test_quota_rejects_requests_and_limits_load() -> void:
	var api: ApiService = _company.products.api
	api.online = true
	api.deployment_id = Company.HOME_DEPLOYMENT
	api.developers = 500.0
	api.quota = 1
	api.plan(_settings().api, _settings(), 60.0, 1.0, 0)
	assert_eq(api.load_slots, 1)
	assert_gt(api.last_rejected, 0)
	assert_eq(api.last_requests, _settings().api.requests_per_slot)


func test_product_load_slows_contracts_on_the_same_machine() -> void:
	_company.open_first_day(0)
	assert_false(_company.offers().is_empty())
	var offer: Contract = _company.offers()[0]
	_company.accept(offer.id, Company.HOME_DEPLOYMENT)
	var alone: SlaResult = _company.predict(offer, Company.HOME_DEPLOYMENT)
	_company.products.launch(_company, Products.API, Company.HOME_DEPLOYMENT)
	_company.products.api.load_slots = 6
	var shared: SlaResult = _company.predict(offer, Company.HOME_DEPLOYMENT)
	assert_gt(shared.estimate.vram_required_gb, alone.estimate.vram_required_gb, "L'API occupe du cache KV.")
	assert_eq(_company.concurrent_on(Company.HOME_DEPLOYMENT), offer.workload.concurrent_requests + 6)
	_company.products.api.load_slots = 400
	assert_false(_company.predict(offer, Company.HOME_DEPLOYMENT).ok, "Une API débordée fait rater le contrat.")


func test_a_failing_machine_bills_nothing_and_loses_developers() -> void:
	_company.products.launch(_company, Products.API, Company.HOME_DEPLOYMENT)
	var api: ApiService = _company.products.api
	api.developers = 30.0
	_company.find_deployment(Company.HOME_DEPLOYMENT).down_reason = "Chat sur le clavier"
	var report: DayReport = DayReport.new()
	var reputation: float = _company.reputation.value()
	api.plan(_settings().api, _settings(), 60.0, 1.0, 0)
	var before: float = api.developers
	api.settle(_settings().api, ServiceLevel.evaluate(_company.find_deployment(Company.HOME_DEPLOYMENT),
			_company.find_model(SMALL_MODEL), _data, 1, 0, 600, 300, 10.0, 30.0), _company.ledger, _company.reputation, 0, report)
	assert_false(api.last_ok)
	assert_eq(api.last_revenue_cents, 0)
	assert_lt(api.developers, before)
	assert_lt(_company.reputation.value(), reputation)


func test_chat_converts_free_users_and_bills_subscriptions() -> void:
	_company.tier.index = _settings().chat.min_tier
	_company.products.launch(_company, Products.CHAT, Company.HOME_DEPLOYMENT)
	var chat: ChatService = _company.products.chat
	for day: int in 10:
		_company.end_day(day, day)
	assert_gt(chat.free_users, 0.0)
	assert_gt(chat.pro_users, 0.0)
	assert_eq(chat.pro_history.size(), 10)
	chat.pro_users = 30.0
	chat.online = true
	assert_eq(chat.daily_revenue_cents(), roundi(30.0 * chat.price_cents / ChatService.DAYS_PER_MONTH))


func test_a_stingy_free_quota_converts_more_but_signs_up_fewer() -> void:
	var stingy: ChatService = ChatService.new()
	var generous: ChatService = ChatService.new()
	for chat: ChatService in [stingy, generous]:
		chat.price_cents = _settings().chat.default_price_cents
		chat.free_users = 1000.0
	stingy.free_quota = _settings().chat.free_quota_steps[0]
	generous.free_quota = _settings().chat.free_quota_steps[-1]
	stingy.plan(_settings().chat, _settings(), 60.0, 1.0, 1)
	generous.plan(_settings().chat, _settings(), 60.0, 1.0, 1)
	assert_gt(stingy.last_conversions, generous.last_conversions)
	assert_lt(stingy.last_signups, generous.last_signups)


func test_an_outage_makes_subscribers_leave() -> void:
	var chat: ChatService = ChatService.new()
	chat.online = true
	chat.price_cents = _settings().chat.default_price_cents
	chat.last_fair_cents = chat.price_cents
	chat.free_users = 1000.0
	chat.pro_users = 100.0
	var down: SlaResult = SlaResult.new()
	down.fail("Panne")
	chat.settle(_settings().chat, down, _company.ledger, _company.reputation, 0, DayReport.new())
	assert_lt(chat.pro_users, 100.0 * (1.0 - _settings().chat.pro_churn))
	assert_gt(chat.last_revenue_cents, 0, "Les abonnés du jour ont quand même payé.")


func test_events_change_the_audience() -> void:
	for event: ProductEvent in _settings().events:
		var products: Products = Products.create(_settings(), 3)
		products.api.developers = 100.0
		products.chat.free_users = 100.0
		products.chat.pro_users = 10.0
		products.apply_event(event, 0)
		var changed: bool = products.api.developers != 100.0 or products.chat.free_users != 100.0 \
				or products.chat.pro_users != 10.0
		assert_true(changed, "%s change quelque chose." % event.id)


func test_cannot_release_a_machine_that_runs_a_product() -> void:
	_company.tier.index = 4
	_company.ledger.credit(10_000_000, &"test", "test", 0)
	var offer: ServerOffer = _data.providers.all()[0].offers[0]
	assert_eq(_company.rent_server(offer.id, 0, 0), "")
	var rented: Deployment = _company.rentals()[0]
	_company.deploy(rented.id, SMALL_MODEL, QUANT)
	_company.products.launch(_company, Products.API, rented.id)
	assert_ne(_company.release_server(rented.id), "")
	_company.products.stop(Products.API)
	assert_eq(_company.release_server(rented.id), "")


func test_settings_steps_and_save_round_trip() -> void:
	var products: Products = _company.products
	assert_ne(products.set_api_price(_settings(), 1), "", "Un prix hors grille est refusé.")
	assert_eq(products.set_api_price(_settings(), _settings().api.price_steps_cents[0]), "")
	assert_eq(products.set_api_quota(_settings(), _settings().api.quota_steps[2]), "")
	_company.tier.index = 4
	products.launch(_company, Products.API, Company.HOME_DEPLOYMENT)
	products.launch(_company, Products.CHAT, Company.HOME_DEPLOYMENT)
	for day: int in 3:
		_company.end_day(day, day)
	var restored: Company = CompanyCodec.decode(ExactFloats.unpack(ExactFloats.pack(CompanyCodec.encode(_company))), _data)
	assert_eq(restored.products.to_dict(), products.to_dict())
	assert_eq(ProductMarket.step(_settings().api.quota_steps, 3, 1), 4)
	assert_eq(ProductMarket.step(_settings().api.quota_steps, 3, -1), 2)
