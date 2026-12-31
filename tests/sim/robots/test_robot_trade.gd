extends GutTest
## Ce qui rend les robots rentables : grades, agences, marché, remboursement et
## retour au métier après une commande de flotte.

const SMALL: StringName = &"gemmo_2_2b"

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 78)
	_company.goals.enabled = false
	_company.ledger.credit(50_000_000_00, &"test", "test", 0)


func _line() -> RobotLine:
	assert_eq(_company.robots.design(_company, "Robert", &"aspi", &"menage", SMALL, &"q4"), "")
	return _company.robots.lines[-1]


func test_ranks_are_ordered_and_pay_more() -> void:
	var ranks: Array[RobotRank] = _data.robots.ranks
	assert_eq(ranks[0].days, 0)
	for index: int in range(1, ranks.size()):
		assert_gt(ranks[index].days, ranks[index - 1].days)
		assert_gt(ranks[index].pay, ranks[index - 1].pay)


func test_a_line_climbs_then_forgets_a_little() -> void:
	var line: RobotLine = _line()
	var promoted: RobotRank = null
	for day: int in _data.robots.ranks[1].days:
		promoted = RobotCareer.work_day(_data.robots, line)
	assert_eq(promoted, _data.robots.ranks[1], "Promu le bon soir.")
	var before: int = line.experience
	RobotCareer.forget(line, RobotCareer.REFLASH_KEEP)
	assert_lt(line.experience, before)
	assert_gt(line.experience, 0)


func test_experience_pays() -> void:
	var line: RobotLine = _line()
	var job: RobotJob = _data.robots.find_job(line.job_id)
	var quality: float = _company.robots.quality_of(_company, line)
	assert_gt(RobotYield.net_cents(_company, job, quality, _data.robots.ranks[-1]),
			RobotYield.net_cents(_company, job, quality, _data.robots.ranks[0]))


func test_a_first_robot_pays_itself_back() -> void:
	var line: RobotLine = _line()
	var job: RobotJob = _data.robots.find_job(line.job_id)
	var days: int = RobotYield.payback_days(_company, _data.robots.find_chassis(&"aspi"), job, _company.robots.quality_of(_company, line), _data.robots.ranks[0])
	assert_between(days, 1, 45, "Un aspirateur se rembourse en un mois et demi au pire.")


func test_agencies_wait_for_their_level() -> void:
	_company.goals.enabled = true
	assert_string_contains(_company.robots.agencies.blocker(_company, &"lille"), "niveau")
	assert_ne(_company.robots.agencies.blocker(_company, &"atlantide"), "")


func test_agencies_change_the_market_and_cost_rent() -> void:
	var job: RobotJob = _data.robots.find_job(&"menage")
	var before: int = RobotYield.market(_company, job)
	for agency: AgencyDef in _data.robots.agencies:
		_company.robots.agencies.open = [agency.id]
		assert_gt(_company.robots.agencies.rent_cents(_data.robots), 0, "%s a un loyer" % agency.id)
	_company.robots.agencies.open = [&"lille"]
	assert_gte(RobotYield.market(_company, job), before)
	var balance: int = _company.ledger.balance_cents()
	var report: DayReport = DayReport.new()
	_company.robots.agencies.end_day(_company, 0, RngService.new(1), report)
	assert_eq(balance - _company.ledger.balance_cents(), _data.robots.find_agency(&"lille").rent_cents)


func test_closing_gives_a_part_back() -> void:
	_company.robots.agencies.open = [&"lille"]
	var balance: int = _company.ledger.balance_cents()
	assert_eq(_company.robots.agencies.close_agency(_company, &"lille", 0), "")
	assert_eq(_company.ledger.balance_cents() - balance,
			roundi(_data.robots.find_agency(&"lille").price_cents * RobotAgencies.CLOSE_SHARE))
	assert_ne(_company.robots.agencies.close_agency(_company, &"lille", 0), "")


func test_robots_and_agencies_survive_a_save() -> void:
	var line: RobotLine = _line()
	line.experience = 42
	_company.robots.agencies.open = [&"lille", &"berlin"]
	var saved: Dictionary = JSON.parse_string(JSON.stringify(CompanyCodec.encode(_company)))
	var copy: Company = CompanyCodec.decode(saved, _data)
	assert_eq(copy.robots.lines[0].experience, 42)
	assert_eq(copy.robots.agencies.open, _company.robots.agencies.open)
