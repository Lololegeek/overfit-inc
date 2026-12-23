extends GutTest
## Produits grand public : assistants IA vendus en abonnement et gadgets IA
## fabriqués à l'usine. Lancement, charge sur la machine, abonnés, ventes,
## abonnés apportés par les gadgets, et sauvegarde.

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


func _launch(skills: Array[StringName] = [&"agenda"], persona: StringName = &"pote") -> ConsumerAssistant:
	var price: int = _data.consumer.assistants.default_price_cents
	assert_eq(AssistantDesk.launch(_company, "Brioche", persona, skills, Company.HOME_DEPLOYMENT, price, 0), "")
	return _company.store.assistants[-1]


func _gadget(assistant: ConsumerAssistant, options: Array[StringName] = [&"oled"]) -> Gadget:
	var steps: Array[int] = GadgetDesk.price_steps_cents(_data.consumer.gadgets, &"breloque", options)
	assert_eq(GadgetDesk.design(_company, "Bribri", &"breloque", options, assistant.id, steps[3], 0), "")
	return _company.store.gadgets[-1]


func test_catalog_loads() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.consumer.assistants.personas.size(), 4)
	assert_gte(_data.consumer.assistants.skills.size(), 5)
	assert_gte(_data.consumer.gadgets.forms.size(), 6)
	assert_gte(_data.consumer.gadgets.options.size(), 5)


func test_assistant_needs_tier_and_machine() -> void:
	var garage: Company = Company.create(_data, 2)
	var price: int = _data.consumer.assistants.default_price_cents
	assert_string_contains(AssistantDesk.launch(garage, "A", &"pote", [], Company.HOME_DEPLOYMENT, price, 0), "palier")
	garage.tier.index = 1
	assert_string_contains(AssistantDesk.launch(garage, "A", &"pote", [], Company.HOME_DEPLOYMENT, price, 0), "machine")


func test_assistant_gets_subscribers_and_pays() -> void:
	var assistant: ConsumerAssistant = _launch()
	var before: int = _company.ledger.balance_cents()
	for i: int in 5:
		_company.store.end_day(_company, i, i, DayReport.new())
	assert_gt(assistant.users, 10.0, assistant.last_status)
	assert_gt(_company.ledger.balance_cents(), before)
	assert_gt(_company.store.daily_revenue_cents(), 0)


func test_assistant_loads_the_machine() -> void:
	var before: int = _company.concurrent_on(Company.HOME_DEPLOYMENT)
	var assistant: ConsumerAssistant = _launch([&"voix"])
	assistant.users = 5000.0
	_company.store.end_day(_company, 0, 0, DayReport.new())
	assert_gt(_company.concurrent_on(Company.HOME_DEPLOYMENT), before)
	assert_gt(_company.kv_tokens_on(Company.HOME_DEPLOYMENT), 0)


func test_voice_costs_more_load_than_agenda() -> void:
	var settings: AssistantSettings = _data.consumer.assistants
	assert_gt(ConsumerMarket.load_factor(settings, [&"voix"]), ConsumerMarket.load_factor(settings, [&"agenda"]))


func test_overpriced_assistant_signs_fewer_people() -> void:
	var settings: AssistantSettings = _data.consumer.assistants
	var cheap: ConsumerAssistant = ConsumerAssistant.new()
	cheap.persona_id = &"pote"
	cheap.price_cents = settings.price_steps_cents[0]
	var pricey: ConsumerAssistant = ConsumerAssistant.new()
	pricey.persona_id = &"pote"
	pricey.price_cents = settings.price_steps_cents[-1]
	var quality: float = 60.0
	assert_gt(ConsumerMarket.signups(settings, _data.products, cheap, quality, 1.0, 1),
			ConsumerMarket.signups(settings, _data.products, pricey, quality, 1.0, 1))


func test_gadget_order_arrives_and_sells() -> void:
	var assistant: ConsumerAssistant = _launch()
	var gadget: Gadget = _gadget(assistant)
	var before: int = _company.ledger.balance_cents()
	assert_eq(GadgetDesk.order(_company, gadget.id, 200, 0, 0), "")
	assert_lt(_company.ledger.balance_cents(), before, "Le lot se paie à la commande.")
	assert_eq(gadget.building(), 200)
	var lead: int = _data.consumer.gadgets.lead_days
	for day: int in range(0, lead + 4):
		_company.store.end_day(_company, day, day, DayReport.new())
	assert_eq(gadget.building(), 0)
	assert_gt(gadget.sold_total, 0, "Des gens achètent le gadget.")
	assert_eq(gadget.stock + gadget.sold_total <= 200, true)


func test_gadget_buyers_subscribe_to_the_assistant() -> void:
	var assistant: ConsumerAssistant = _launch()
	var gadget: Gadget = _gadget(assistant)
	gadget.stock = 500
	assistant.users = 0.0
	_company.funding.add_hype(80.0)
	GadgetDesk.end_day(_company, _company.store, 0, 0, DayReport.new())
	assert_gt(gadget.last_sold, 0)
	assert_almost_eq(assistant.users, gadget.last_sold * _data.consumer.gadgets.activation, 0.01)


func test_gadget_without_assistant_is_refused() -> void:
	var error: String = GadgetDesk.design(_company, "X", &"breloque", [], 99, 9900, 0)
	assert_string_contains(error, "assistant")


func test_big_batches_cost_less_per_unit() -> void:
	var assistant: ConsumerAssistant = _launch()
	var gadget: Gadget = _gadget(assistant)
	var settings: GadgetSettings = _data.consumer.gadgets
	var small: float = ConsumerMarket.batch_cost_cents(settings, gadget, 200) / 200.0
	var big: float = ConsumerMarket.batch_cost_cents(settings, gadget, 20000) / 20000.0
	assert_lt(big, small)


func test_selling_the_machine_takes_assistants_offline() -> void:
	var assistant: ConsumerAssistant = _launch()
	_company.store.orphan(Company.HOME_DEPLOYMENT)
	assert_false(assistant.online)
	assert_eq(_company.store.load_slots_on(Company.HOME_DEPLOYMENT), 0)


func test_store_survives_a_save() -> void:
	var assistant: ConsumerAssistant = _launch([&"courses", &"memoire"])
	var gadget: Gadget = _gadget(assistant, [&"camera", &"reseau"])
	GadgetDesk.order(_company, gadget.id, 50, 3, 0)
	assistant.users = 1234.5
	var copy: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(copy.store.assistants.size(), 1)
	assert_eq(copy.store.assistants[0].skills, assistant.skills)
	assert_almost_eq(copy.store.assistants[0].users, 1234.5, 0.01)
	assert_eq(copy.store.gadgets[0].options, gadget.options)
	assert_eq(copy.store.gadgets[0].building(), 50)
	assert_eq(copy.store.next_gadget_id, _company.store.next_gadget_id)


func test_first_gadget_unlocks_a_trophy() -> void:
	var assistant: ConsumerAssistant = _launch()
	_gadget(assistant)
	var unlocked: Array[AchievementDef] = _company.check_achievements(1)
	assert_true(unlocked.any(func(def: AchievementDef) -> bool: return def.id == &"first_gadget"))


func test_old_saves_without_store_still_load() -> void:
	var raw: Dictionary = CompanyCodec.encode(_company)
	raw.erase("store")
	var copy: Company = CompanyCodec.decode(raw, _data)
	assert_not_null(copy.store)
	assert_eq(copy.store.assistants.size(), 0)


func test_first_launches_bring_mails() -> void:
	var before: int = _company.mailbox.messages().size()
	var assistant: ConsumerAssistant = _launch()
	_gadget(assistant)
	assert_eq(_company.mailbox.messages().size(), before + 2, "Mega écrit, puis l'usine.")


func test_overloaded_assistant_gets_no_one_and_earns_nothing() -> void:
	var assistant: ConsumerAssistant = _launch([&"voix"])
	assistant.users = 200_000.0
	var before: int = _company.ledger.balance_cents()
	_company.store.end_day(_company, 0, 0, DayReport.new())
	assert_ne(assistant.last_status, "En ligne", "200 000 abonnés vocaux ne tiennent pas sur la RX 6600.")
	assert_eq(assistant.last_signups, 0)
	assert_eq(assistant.last_revenue_cents, 0)
	assert_eq(_company.ledger.balance_cents(), before)
	assert_lt(assistant.users, 200_000.0)
