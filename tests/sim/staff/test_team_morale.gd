extends GutTest
## Moral de l'équipe : dérive, pannes, licenciements, fête, rendement,
## démissions et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 17)
	_company.goals.enabled = false
	_company.open_first_day(0)


func _settings() -> MoraleSettings:
	return _data.staff.morale


func _hire(count: int) -> void:
	for index: int in count:
		_company.staff.add_special("Personne %d" % index, &"intern", &"suspiciously_normal", 1000, 0)


func test_morale_settings_load() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_not_null(_settings())
	assert_almost_eq(_company.staff.morale.value, _settings().start, 0.001)
	assert_false(_settings().quit_lines.is_empty())
	for line: String in _settings().quit_lines:
		assert_true(line.contains("{name}"), line)


func test_morale_drifts_back_toward_the_target() -> void:
	var morale: TeamMorale = TeamMorale.create(_settings())
	morale.value = 100.0
	morale.end_day(_settings(), 0)
	assert_lt(morale.value, 100.0)
	assert_gt(morale.value, _settings().target)
	morale.value = 0.0
	morale.end_day(_settings(), 0)
	assert_gt(morale.value, 0.0)


func test_outages_lower_morale_up_to_a_cap() -> void:
	var calm: TeamMorale = TeamMorale.create(_settings())
	var stormy: TeamMorale = TeamMorale.create(_settings())
	var disaster: TeamMorale = TeamMorale.create(_settings())
	calm.end_day(_settings(), 0)
	stormy.end_day(_settings(), _settings().max_outages_counted)
	disaster.end_day(_settings(), 50)
	assert_almost_eq(calm.value - stormy.value, _settings().outage_penalty * _settings().max_outages_counted, 0.001)
	assert_almost_eq(stormy.value, disaster.value, 0.001, "Au-delà du plafond, une panne de plus ne change rien.")


func test_productivity_follows_morale() -> void:
	var morale: TeamMorale = TeamMorale.create(_settings())
	morale.value = _settings().target
	assert_almost_eq(morale.productivity(_settings()), 1.0, 0.0001)
	morale.value = 0.0
	assert_almost_eq(morale.productivity(_settings()), _settings().min_productivity, 0.0001)
	morale.value = 100.0
	assert_almost_eq(morale.productivity(_settings()), _settings().max_productivity, 0.0001)


func test_low_morale_slows_the_lab() -> void:
	_company.staff.add_special("Ada Loss", &"researcher", &"suspiciously_normal", 1000, 0)
	_company.staff.morale.value = 100.0
	var happy: float = _company.lab_speed_multiplier()
	_company.staff.morale.value = 0.0
	assert_lt(_company.lab_speed_multiplier(), happy, "Une équipe à bout entraîne moins vite.")


func test_firing_hurts_the_people_who_stay() -> void:
	_hire(2)
	var before: float = _company.staff.morale.value
	assert_eq(_company.fire(_company.staff.employees[0].id, 0), "")
	assert_almost_eq(_company.staff.morale.value, before - _settings().fire_penalty, 0.001)


func test_a_party_costs_money_raises_morale_and_has_a_cooldown() -> void:
	assert_ne(_company.throw_party(0, 0), "", "Pas de fête sans équipe.")
	_hire(3)
	_company.staff.morale.value = 40.0
	var cost: int = _company.party_cost_cents()
	assert_eq(cost, roundi(_settings().party_cost_per_person_eur * 100.0 * 3))
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.throw_party(2, 0), "")
	assert_eq(_company.ledger.balance_cents(), before - cost)
	assert_almost_eq(_company.staff.morale.value, 40.0 + _settings().party_gain, 0.001)
	assert_ne(_company.throw_party(3, 0), "", "Une fête par semaine, pas plus.")
	assert_eq(_company.throw_party(2 + _settings().party_cooldown_days, 0), "")


func test_party_prices_grow_with_the_tier() -> void:
	_hire(2)
	var small: int = _company.party_cost_cents()
	_company.tier.index = 2
	assert_gt(_company.party_cost_cents(), small)


func test_rock_bottom_morale_makes_someone_quit() -> void:
	_hire(6)
	var quit: bool = false
	for day: int in 120:
		_company.staff.morale.value = 0.0
		var report: DayReport = _company.end_day(day, day * 1440)
		if _company.staff.size() < 6:
			quit = true
			assert_true(report.lines.any(func(line: String) -> bool: return line.begins_with("Équipe · ")))
			break
	assert_true(quit, "À zéro de moral, quelqu'un finit par partir.")


func test_team_events_can_move_morale() -> void:
	var dinner: TeamEvent = null
	for event: TeamEvent in _data.staff.team_events:
		if event.id == &"team_dinner":
			dinner = event
	assert_not_null(dinner)
	assert_gt(dinner.morale, 0.0)
	_hire(1)
	var before: float = _company.staff.morale.value
	TeamEvents.apply(dinner, _company.staff.employees[0], _company.staff, _company.ledger, _company.reputation, RngService.new(1), 0)
	assert_gt(_company.staff.morale.value, before)


func test_morale_is_saved() -> void:
	_hire(2)
	_company.staff.morale.value = 33.0
	_company.throw_party(4, 0)
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_almost_eq(restored.staff.morale.value, _company.staff.morale.value, 0.001)
	assert_eq(restored.staff.morale.last_party_day, 4)


func test_parties_count_toward_the_party_trophy() -> void:
	var party: GoalCondition = GoalCondition.new()
	party.type = GoalCondition.PARTIES
	party.value = 1.0
	var mood: GoalCondition = GoalCondition.new()
	mood.type = GoalCondition.MORALE
	mood.value = 80.0
	assert_almost_eq(mood.measure(_company), 0.0, 0.001, "Pas d'équipe, pas de moral à mesurer.")
	_hire(2)
	assert_eq(_company.throw_party(0, 0), "")
	assert_eq(_company.stats.parties_thrown, 1)
	assert_gte(party.measure(_company), party.value)
	assert_gte(mood.measure(_company), mood.value)
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.stats.parties_thrown, 1)


func test_the_day_report_warns_once_when_morale_turns_low() -> void:
	_hire(6)
	_company.staff.morale.value = 5.0
	var warned: Callable = func(report: DayReport) -> bool:
		return report.lines.any(func(line: String) -> bool: return line.contains("Le moral passe sous"))
	var first: DayReport = DayReport.new()
	_company.staff.end_day(_data.staff, _company.ledger, _company.reputation, 0, first)
	assert_true(warned.call(first))
	var second: DayReport = DayReport.new()
	_company.staff.end_day(_data.staff, _company.ledger, _company.reputation, 0, second)
	assert_false(warned.call(second), "Une seule alerte tant que le moral reste bas.")
	_company.staff.morale.value = 80.0
	_company.staff.end_day(_data.staff, _company.ledger, _company.reputation, 0, DayReport.new())
	_company.staff.morale.value = 5.0
	var third: DayReport = DayReport.new()
	_company.staff.end_day(_data.staff, _company.ledger, _company.reputation, 0, third)
	assert_true(warned.call(third), "Nouvelle alerte après être remonté.")
