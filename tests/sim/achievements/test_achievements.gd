extends GutTest
## Trophées : données valides, déblocage une seule fois, compteurs de pannes
## et de licenciements, sauvegarde, rien en mode Sandbox.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 55)
	_company.goals.enabled = false


func test_achievement_data_is_valid() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	assert_gte(_data.achievements.size(), 15)
	assert_eq(int(_data.achievements.find(&"all_follies").condition.value), _data.megaprojects.projects.size(),
			"« Collection complète » demande tous les mégaprojets.")


func test_nothing_unlocked_at_the_start() -> void:
	assert_eq(_company.check_achievements(0).size(), 0)


func test_unlocks_once_and_remembers_the_day() -> void:
	_company.stats.contracts_signed = 1
	var fresh: Array[AchievementDef] = _company.check_achievements(4)
	assert_eq(fresh.size(), 1)
	assert_eq(fresh[0].id, &"first_contract")
	assert_eq(_company.achievements.unlocked[&"first_contract"], 4)
	assert_eq(_company.check_achievements(5).size(), 0, "Pas deux fois le même trophée.")


func test_new_conditions_measure_the_company() -> void:
	_company.stats.outages = 25
	_company.street.purchases = 10
	_company.funding.add_hype(95.0)
	var ids: Array[StringName] = []
	for def: AchievementDef in _company.check_achievements(0):
		ids.append(def.id)
	for expected: StringName in [&"first_outage", &"outage_regular", &"street_regular", &"max_hype"]:
		assert_has(ids, expected)


func test_rank_trophies_need_the_first_place() -> void:
	_company.stats.best_season_rank = 2
	var ids: Array[StringName] = []
	for def: AchievementDef in _company.check_achievements(0):
		ids.append(def.id)
	assert_does_not_have(ids, &"season_champion", "Deuxième ne suffit pas.")
	_company.stats.best_season_rank = 1
	ids.clear()
	for def: AchievementDef in _company.check_achievements(1):
		ids.append(def.id)
	assert_has(ids, &"season_champion")


func test_firing_counts_for_the_hr_trophy() -> void:
	_company.tier.index = 4
	_company.staff.refresh_candidates(_data.staff, 4, 0)
	var candidate: Employee = _company.staff.candidates[0]
	assert_eq(_company.hire(candidate.id, 0), "")
	assert_eq(_company.fire(candidate.id, 0), "")
	assert_eq(_company.stats.staff_fired, 1)


func test_day_outages_are_counted() -> void:
	var report: DayReport = _company.end_day(0, 0)
	assert_eq(_company.stats.outages, report.outages)


func test_sandbox_unlocks_nothing() -> void:
	_company.stats.contracts_signed = 3
	_company.sandbox = true
	assert_eq(_company.check_achievements(0).size(), 0)


func test_trophies_survive_a_save() -> void:
	_company.stats.contracts_signed = 1
	_company.stats.staff_fired = 2
	_company.check_achievements(7)
	var copy: Company = CompanyCodec.decode(JSON.parse_string(JSON.stringify(CompanyCodec.encode(_company))), _data)
	assert_true(copy.achievements.is_unlocked(&"first_contract"))
	assert_eq(copy.achievements.unlocked[&"first_contract"], 7)
	assert_eq(copy.stats.staff_fired, 2)


func test_long_haul_trophies_wait_for_big_numbers() -> void:
	_company.stats.outages = 99
	_company.stats.contracts_completed = 200
	var ids: Array[StringName] = []
	for def: AchievementDef in _company.check_achievements(0):
		ids.append(def.id)
	assert_has(ids, &"contract_legend")
	assert_does_not_have(ids, &"outage_legend", "99 pannes, ce n'est pas encore la collection complète.")
	_company.stats.outages = 100
	ids.clear()
	for def: AchievementDef in _company.check_achievements(1):
		ids.append(def.id)
	assert_has(ids, &"outage_legend")
	for id: StringName in [&"weekly_addict", &"feed_star", &"two_years"]:
		assert_not_null(_data.achievements.find(id), String(id))
