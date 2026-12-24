extends GutTest
## Niveaux de l'entreprise (`CompanyLevel`, `LevelCatalog`, data/levels.json).

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_the_level_file_reads_cleanly() -> void:
	assert_true(_data.is_valid(), "%s" % [_data.errors()])
	assert_gt(_data.levels.size(), 10)
	assert_eq(_data.levels.at(1).xp, 0)


func test_every_unlock_is_something_the_game_knows() -> void:
	for def: LevelDef in _data.levels.all():
		for feature: StringName in def.unlocks:
			assert_true(LevelFeatures.is_known(feature), "« %s » au niveau %d" % [feature, def.number])
	for app: OsApp in OsApps.all():
		assert_true(_data.levels.start.has(app.id) or _data.levels.is_gated(app.id), "%s a un niveau" % app.id)


func test_a_new_company_starts_at_level_one_with_only_the_basics() -> void:
	var company: Company = Company.create(_data, 3)
	assert_eq(CompanyLevel.level(company), 1)
	assert_eq(CompanyLevel.xp(company), 0)
	assert_false(CompanyLevel.has(company, &"street"))
	assert_false(CompanyLevel.has(company, &"challenges"))
	assert_true(CompanyLevel.has(company, &"client_hub"))


func test_experience_comes_from_what_the_company_did() -> void:
	var company: Company = Company.create(_data, 3)
	company.stats.contracts_signed = 2
	company.stats.contracts_completed = 1
	company.stats.days_played = 3
	var rates: Dictionary[StringName, int] = _data.levels.xp
	assert_eq(CompanyLevel.xp(company), 2 * rates[&"contract_signed"] + rates[&"contract_completed"] + 3 * rates[&"day_played"])
	company.goals.completed = 2
	assert_eq(CompanyLevel.xp(company), 2 * rates[&"contract_signed"] + rates[&"contract_completed"] + 3 * rates[&"day_played"]
			+ 2 * rates[&"goal_base"] + rates[&"goal_step"])


func test_the_first_client_opens_the_street() -> void:
	var company: Company = Company.create(_data, 3)
	company.goals.completed = 1
	assert_gte(CompanyLevel.level(company), 2)
	assert_true(CompanyLevel.has(company, &"street"))
	assert_false(CompanyLevel.has(company, &"car"))


func test_progress_counts_inside_the_current_level() -> void:
	var company: Company = Company.create(_data, 3)
	company.stats.days_played = 4
	var step: Vector2i = CompanyLevel.progress(company)
	assert_eq(step.x, 4 * _data.levels.xp[&"day_played"])
	assert_eq(step.y, _data.levels.at(2).xp)
	company.stats.contracts_signed = 100000
	assert_eq(CompanyLevel.level(company), _data.levels.size())
	assert_eq(CompanyLevel.progress(company), Vector2i.ZERO, "rien après le dernier niveau")


func test_sandbox_has_everything() -> void:
	var company: Company = Company.create(_data, 3)
	company.sandbox = true
	assert_eq(CompanyLevel.level(company), _data.levels.size())
	assert_true(CompanyLevel.has(company, &"folies"))


func test_weekly_challenges_wait_for_their_level() -> void:
	var company: Company = Company.create(_data, 3)
	company.open_first_day(0)
	for day: int in 3:
		company.end_day(day, (day + 1) * 1440)
	assert_true(company.challenges.current.is_empty() or CompanyLevel.has(company, &"challenges"),
			"pas de défi avant le niveau des défis")


func test_old_saves_keep_their_level_from_what_they_did() -> void:
	var company: Company = Company.create(_data, 3)
	company.goals.completed = 9
	company.stats.contracts_signed = 60
	company.stats.contracts_completed = 50
	company.stats.days_played = 40
	var saved: Dictionary = CompanyCodec.encode(company)
	var loaded: Company = CompanyCodec.decode(saved, _data)
	assert_eq(CompanyLevel.level(loaded), CompanyLevel.level(company))
	assert_gte(CompanyLevel.level(loaded), 7)
