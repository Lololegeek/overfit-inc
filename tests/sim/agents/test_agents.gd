extends GutTest
## Agents IA : catalogue, lancement sur une machine qui sert un modèle, charge
## partagée avec les contrats, effets du soir, bêtises, pause et sauvegarde.

const MODEL: StringName = &"qwan_2_5_7b"
const QUANT: StringName = &"q4"

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 31)
	_company.goals.enabled = false
	_company.ledger.credit(100_000_00, &"test", "test", 0)
	assert_eq(_company.deploy(Company.HOME_DEPLOYMENT, MODEL, QUANT), "")


func _launch(role: StringName, autonomy: StringName = &"semi", tools: Array[StringName] = []) -> Agent:
	assert_eq(_company.agents.launch(_company, "Claudette", role, Company.HOME_DEPLOYMENT, autonomy, tools, 0), "")
	return _company.agents.agents[-1]


func test_catalog_loads() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.agents.roles.size(), 6)
	assert_eq(_data.agents.autonomy.size(), 3)
	assert_gte(_data.agents.tools.size(), 4)


func test_needs_a_serving_machine() -> void:
	var empty: Company = Company.create(_data, 1)
	var error: String = empty.agents.launch(empty, "A", &"codeur", Company.HOME_DEPLOYMENT, &"semi", [], 0)
	assert_string_contains(error, "machine")


func test_agents_load_the_machine() -> void:
	var before: int = _company.concurrent_on(Company.HOME_DEPLOYMENT)
	_launch(&"sav")
	assert_eq(_company.concurrent_on(Company.HOME_DEPLOYMENT) - before, _data.agents.slots_per_agent)
	assert_gt(_company.kv_tokens_on(Company.HOME_DEPLOYMENT), 0)


func test_revenue_agent_earns_money() -> void:
	var agent: Agent = _launch(&"sav")
	var before: int = _company.ledger.balance_cents()
	_company.agents.end_day(_company, 0, DayReport.new())
	assert_gt(agent.last_output, 0.0, "La RX 6600 tient un agent : %s" % agent.last_status)
	assert_gt(_company.ledger.balance_cents(), before)


func test_factor_agent_boosts_the_company_next_day() -> void:
	_launch(&"demarcheur")
	_company.agents.end_day(_company, 0, DayReport.new())
	assert_gt(_company.megaproject_factor(&"offers"), 1.0, "Le démarcheur amène plus d'offres.")


func test_yolo_does_more_and_breaks_more() -> void:
	var calm: Agent = _launch(&"sav", &"supervise")
	var wild: Agent = _launch(&"sav", &"yolo", [&"carte"] as Array[StringName])
	assert_gt(_company.agents.expected_output(_company, wild), _company.agents.expected_output(_company, calm))
	for day: int in 120:
		_company.agents.end_day(_company, 0, DayReport.new())
	assert_gt(wild.incidents, calm.incidents)


func test_paused_agents_free_the_machine() -> void:
	var agent: Agent = _launch(&"codeur")
	var loaded: int = _company.concurrent_on(Company.HOME_DEPLOYMENT)
	assert_eq(_company.agents.set_active(agent.id, false), "")
	assert_lt(_company.concurrent_on(Company.HOME_DEPLOYMENT), loaded)


func test_agents_survive_a_save() -> void:
	_launch(&"community", &"yolo", [&"navigateur", &"mail"] as Array[StringName])
	_company.agents.end_day(_company, 0, DayReport.new())
	var copy: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(copy.agents.agents.size(), 1)
	assert_eq(copy.agents.agents[0].tools, [&"navigateur", &"mail"] as Array[StringName])
	assert_eq(copy.agents.agents[0].autonomy_id, &"yolo")


func test_old_saves_have_no_agents() -> void:
	var raw: Dictionary = CompanyCodec.encode(_company)
	raw.erase("agents")
	var copy: Company = CompanyCodec.decode(raw, _data)
	assert_true(copy.agents.agents.is_empty())
	assert_eq(copy.megaproject_factor(&"offers"), _company.megaproject_factor(&"offers"))
