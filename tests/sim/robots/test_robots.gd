extends GutTest
## Atelier de robots : catalogue, conception (le cerveau doit tenir dans la
## puce), fabrication, travail du soir, partage du marché, bêtises et sauvegarde.

const SMALL: StringName = &"gemmo_2_2b"
const GOOD: StringName = &"qwan_2_5_7b"
const HUGE: StringName = &"lama_3_1_70b"

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 77)
	_company.goals.enabled = false
	_company.ledger.credit(1_000_000_00, &"test", "test", 0)


func _design(chassis: StringName, job: StringName, model: StringName, quant: StringName = &"q4") -> RobotLine:
	assert_eq(_company.robots.design(_company, "Robert", chassis, job, model, quant), "")
	return _company.robots.lines[-1]


func test_catalog_loads() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.robots.chassis.size(), 5)
	assert_gte(_data.robots.jobs.size(), 6)
	assert_not_null(_data.robots.find_chassis(&"aspi"))


func test_brain_must_fit_the_chip() -> void:
	var error: String = _company.robots.design(_company, "Gros", &"aspi", &"menage", HUGE, &"q4")
	assert_string_contains(error, "ne tient pas")
	var aspi: RobotChassis = _data.robots.find_chassis(&"aspi")
	var quant: Quantization = RobotBrain.best_quant(aspi, _data.models.find(SMALL), _data)
	assert_not_null(quant, "Un petit modèle tient dans l'aspirateur.")


func test_locked_chassis_and_wrong_job_are_refused() -> void:
	assert_string_contains(_company.robots.design(_company, "Drone", &"drone", &"livraison", SMALL, &"q4"), "palier")
	assert_string_contains(_company.robots.design(_company, "Aspi", &"aspi", &"salon", SMALL, &"q4"), "ne sait pas")


func test_built_robots_arrive_then_earn_money() -> void:
	var line: RobotLine = _design(&"aspi", &"menage", SMALL)
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.robots.build(_company, line.id, 3, 1, 0), "")
	assert_eq(before - _company.ledger.balance_cents(), 3 * _data.robots.find_chassis(&"aspi").price_cents)
	assert_eq(line.building(), 3)
	var report: DayReport = DayReport.new()
	_company.robots.end_day(_company, 1, 0, report)
	assert_eq(line.units, 3, "Sortis de la chaîne le lendemain.")
	assert_gt(line.last_revenue_cents, 0, "Ils travaillent dès le premier soir.")


func test_better_brain_earns_more() -> void:
	var dumb: RobotLine = _design(&"aspi", &"menage", &"superdragon_gpt5_3b")
	var smart: RobotLine = _design(&"aspi", &"vigile", &"phee_3_mini", &"q4")
	var job: RobotJob = _data.robots.find_job(&"vigile")
	assert_gt(job.success(_company.robots.quality_of(_company, smart)), job.success(_company.robots.quality_of(_company, dumb)))


func test_market_is_shared() -> void:
	var line: RobotLine = _design(&"aspi", &"menage", SMALL)
	line.units = 10
	_company.robots.end_day(_company, 1, 0, DayReport.new())
	var ten: int = line.last_revenue_cents
	line.units = 50
	_company.robots.end_day(_company, 2, 0, DayReport.new())
	assert_lt(line.last_revenue_cents, ten * 5, "Au-delà du marché, les robots en plus n'ont plus de clients.")


func test_incidents_happen_sometimes() -> void:
	var line: RobotLine = _design(&"aspi", &"vigile", &"superdragon_gpt5_3b")
	line.units = 30
	for day: int in 60:
		_company.robots.end_day(_company, day, 0, DayReport.new())
	assert_gt(_company.robots.incidents_total, 0)


func test_scrap_refunds_a_third() -> void:
	var line: RobotLine = _design(&"aspi", &"menage", SMALL)
	_company.robots.build(_company, line.id, 10, 1, 0)
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.robots.scrap(_company, line.id, 0), "")
	assert_eq(_company.ledger.balance_cents() - before, roundi(10 * _data.robots.find_chassis(&"aspi").price_cents * Robots.SCRAP_SHARE))
	assert_true(_company.robots.lines.is_empty())


func test_robots_survive_a_save() -> void:
	var line: RobotLine = _design(&"aspi", &"menage", SMALL)
	_company.robots.build(_company, line.id, 4, 1, 0)
	_company.robots.end_day(_company, 1, 0, DayReport.new())
	var copy: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(copy.robots.lines.size(), 1)
	assert_eq(copy.robots.lines[0].name, "Robert")
	assert_eq(copy.robots.lines[0].units, 4)
	assert_eq(copy.robots.built_total, 4)


func test_old_saves_have_an_empty_workshop() -> void:
	var raw: Dictionary = CompanyCodec.encode(_company)
	raw.erase("robots")
	var copy: Company = CompanyCodec.decode(raw, _data)
	assert_not_null(copy.robots)
	assert_true(copy.robots.lines.is_empty())


func test_first_robot_unlocks_a_trophy() -> void:
	var line: RobotLine = _design(&"aspi", &"menage", SMALL)
	_company.robots.build(_company, line.id, 1, 1, 0)
	var unlocked: Array[AchievementDef] = _company.check_achievements(1)
	assert_true(unlocked.any(func(def: AchievementDef) -> bool: return def.id == &"first_robot"))
