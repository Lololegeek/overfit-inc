extends GutTest
## Équipe : candidats, embauche, salaires, effets sur l'entreprise,
## licenciement et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 91)
	_company.goals.enabled = false
	_company.open_first_day(0)


func _candidate(role_id: StringName, quirk_id: StringName = &"suspiciously_normal") -> Employee:
	var employee: Employee = Employee.new(900 + _company.staff.candidates.size(), "Test Gradient", role_id, quirk_id, 10000)
	_company.staff.candidates.append(employee)
	return employee


func test_data_loads_roles_quirks_and_names() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_not_null(_data.staff.find_role(&"mlops"))
	assert_not_null(_data.staff.find_quirk(&"ex_alibubba"))
	assert_true(_data.staff.find_quirk(&"ex_alibubba").hidden)
	assert_false(_data.staff.open_quirks().has(_data.staff.find_quirk(&"ex_alibubba")))


func test_candidates_arrive_on_day_one_and_only_for_reachable_roles() -> void:
	assert_eq(_company.staff.candidates.size(), _data.staff.candidates)
	for candidate: Employee in _company.staff.candidates:
		assert_lte(_data.staff.find_role(candidate.role_id).min_tier, 0)
		assert_false(_data.staff.find_quirk(candidate.quirk_id).hidden)
		assert_false(candidate.name.is_empty())


func test_candidates_refresh_each_week() -> void:
	var first: int = _company.staff.candidates[0].id
	_company.staff.refresh_candidates(_data.staff, 0, 3)
	assert_eq(_company.staff.candidates[0].id, first, "Pas de nouveaux CV avant la fin de la semaine.")
	_company.staff.refresh_candidates(_data.staff, 0, _data.staff.refresh_days)
	assert_ne(_company.staff.candidates[0].id, first)


func test_hiring_moves_a_candidate_into_the_team_and_pays_salaries() -> void:
	var candidate: Employee = _company.staff.candidates[0]
	assert_eq(_company.hire(candidate.id, 0), "")
	assert_eq(_company.staff.size(), 1)
	assert_eq(_company.stats.staff_hired, 1)
	assert_null(_company.staff.find_candidate(candidate.id))
	var before: int = _company.ledger.balance_cents()
	var report: DayReport = _company.end_day(0, 0)
	assert_true(report.lines.any(func(line: String) -> bool: return line.begins_with("Salaires")))
	assert_lte(_company.ledger.balance_cents(), before + report.income_cents - candidate.salary_cents)


func test_senior_roles_wait_for_a_bigger_company() -> void:
	var lawyer: Employee = _candidate(&"lawyer")
	assert_ne(_company.hire(lawyer.id, 0), "")
	_company.tier.index = 2
	assert_eq(_company.hire(lawyer.id, 0), "")


func test_mlops_reduces_outages_and_researchers_speed_up_the_lab() -> void:
	assert_almost_eq(_company.outage_multiplier(), 1.0, 0.0001)
	_company.tier.index = 1
	_company.hire(_candidate(&"mlops").id, 0)
	assert_lt(_company.outage_multiplier(), 1.0)
	assert_almost_eq(_company.lab_speed_multiplier(), 1.0, 0.0001)
	_company.hire(_candidate(&"researcher").id, 0)
	assert_gt(_company.lab_speed_multiplier(), 1.0)


func test_outages_never_drop_below_the_floor() -> void:
	_company.tier.index = 1
	for i: int in 12:
		_company.hire(_candidate(&"mlops", &"workaholic").id, 0)
	assert_almost_eq(_company.outage_multiplier(), StaffEffects.MIN_OUTAGE_FACTOR, 0.0001)


func test_firing_pays_severance() -> void:
	var candidate: Employee = _company.staff.candidates[0]
	_company.hire(candidate.id, 0)
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.fire(candidate.id, 0), "")
	assert_eq(_company.staff.size(), 0)
	assert_eq(_company.ledger.balance_cents(), before - candidate.salary_cents * _data.staff.severance_days)
	assert_ne(_company.fire(candidate.id, 0), "", "On ne licencie pas deux fois la même personne.")


func test_anecdotes_use_the_employee_name() -> void:
	var candidate: Employee = _company.staff.candidates[0]
	_company.hire(candidate.id, 0)
	var line: String = _company.staff.anecdote(_data.staff)
	assert_false(line.contains("{name}"))


func test_team_is_saved_and_restored() -> void:
	var candidate: Employee = _company.staff.candidates[0]
	_company.hire(candidate.id, 0)
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.staff.size(), 1)
	assert_eq(restored.staff.employees[0].name, candidate.name)
	assert_eq(restored.staff.employees[0].salary_cents, candidate.salary_cents)
	assert_eq(restored.staff.candidates.size(), _company.staff.candidates.size())
	assert_eq(restored.staff.next_id, _company.staff.next_id)
	assert_eq(restored.stats.staff_hired, 1)


func test_new_quirks_trade_one_strength_for_one_weakness() -> void:
	var vibe: Array[Employee] = [Employee.new(1, "Test Vibe", &"intern", &"vibe_coder", 10000)]
	var effects: StaffEffects = StaffEffects.of(vibe, _data.staff)
	assert_gt(effects.outage_factor(), 1.0, "Le code « aux vibes » casse plus souvent.")
	var hunter: StaffQuirk = _data.staff.find_quirk(&"bench_hunter")
	assert_gt(float(hunter.effects[&"lab_speed"]), 0.0)
	assert_lt(float(hunter.effects[&"reputation_per_day"]), 0.0)
	for quirk_id: StringName in [&"vibe_coder", &"prompt_poet", &"bench_hunter", &"pigeon_friend"]:
		var quirk: StaffQuirk = _data.staff.find_quirk(quirk_id)
		assert_not_null(quirk, String(quirk_id))
		assert_false(quirk.hidden)
		for line: String in quirk.lines:
			assert_true(line.contains("{name}"), line)


func test_candidates_never_share_a_name() -> void:
	var data: GameData = GameData.load_all()
	for seed_value: int in 40:
		var staff: Staff = Staff.create(seed_value)
		staff.refresh_candidates(data.staff, 4, 0)
		var names: Dictionary = {}
		for candidate: Employee in staff.candidates:
			assert_false(names.has(candidate.name), "doublon %s (seed %d)" % [candidate.name, seed_value])
			names[candidate.name] = true
