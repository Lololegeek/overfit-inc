extends GutTest
## Événements d'équipe : données, ciblage par métier ou trait, et effets.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 11)
	_company.goals.enabled = false
	_company.ledger.credit(10_000_00, &"test", "Mécène", 0)


func _event(id: StringName) -> TeamEvent:
	for event: TeamEvent in _data.staff.team_events:
		if event.id == id:
			return event
	return null


func _apply(id: StringName, employee: Employee) -> String:
	return TeamEvents.apply(_event(id), employee, _company.staff, _company.ledger, _company.reputation,
			RngService.new(3), 0)


func test_data_loads_team_events() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.staff.team_events.size(), 10)
	assert_gt(_data.staff.team_event_chance_per_day, 0.0)
	for event: TeamEvent in _data.staff.team_events:
		assert_false(event.lines.is_empty(), "%s a des phrases." % event.id)
		if not event.role_id.is_empty():
			assert_not_null(_data.staff.find_role(event.role_id), "%s vise un vrai métier." % event.id)
		if not event.quirk_id.is_empty():
			assert_not_null(_data.staff.find_quirk(event.quirk_id), "%s vise un vrai trait." % event.id)


func test_events_only_target_the_right_people() -> void:
	_company.staff.add_special("Kévin Token", &"intern", &"buzzwords", 3000, 0)
	var ids: Array[StringName] = []
	for event: TeamEvent in TeamEvents.candidates(_data.staff, _company.staff):
		ids.append(event.id)
	assert_true(ids.has(&"intern_unplug"))
	assert_false(ids.has(&"sales_deal"), "Pas de commercial, pas de vente.")
	assert_false(ids.has(&"team_dinner"), "Il faut trois personnes pour un repas d'équipe.")


func test_poached_employee_leaves_without_severance() -> void:
	var employee: Employee = _company.staff.add_special("Léa Softmax", &"mlops", &"ex_gogol", 9000, 0)
	var before: int = _company.ledger.balance_cents()
	var line: String = _apply(&"poached_gogol", employee)
	assert_string_contains(line, "Léa Softmax")
	assert_eq(_company.staff.size(), 0)
	assert_eq(_company.ledger.balance_cents(), before)


func test_raise_and_cash_effects() -> void:
	var researcher: Employee = _company.staff.add_special("Théo Logit", &"researcher", &"rust", 10000, 0)
	_apply(&"researcher_raise", researcher)
	assert_eq(researcher.salary_cents, 11500)
	var seller: Employee = _company.staff.add_special("Jade Prompt", &"sales", &"buzzwords", 5000, 0)
	var before: int = _company.ledger.balance_cents()
	_apply(&"sales_deal", seller)
	assert_eq(_company.ledger.balance_cents() - before, 25000)


func test_cash_team_events_grow_with_the_scale() -> void:
	var seller: Employee = _company.staff.add_special("Jade Prompt", &"sales", &"buzzwords", 5000, 0)
	var before: int = _company.ledger.balance_cents()
	var line: String = TeamEvents.apply(_event(&"sales_deal"), seller, _company.staff, _company.ledger,
			_company.reputation, RngService.new(3), 0, 20.0)
	assert_eq(_company.ledger.balance_cents() - before, 500000, "Une scale-up signe de plus gros contrats.")
	assert_true(line.contains(Money.format_signed(500000)))


func test_team_events_show_up_in_day_reports() -> void:
	var expected: PackedStringArray = []
	for index: int in 4:
		var employee: Employee = _company.staff.add_special("Employé %d" % index, &"sales", &"buzzwords", 1000, 0)
		for event: TeamEvent in _data.staff.team_events:
			if event.fits(employee):
				for text: String in event.lines:
					expected.append("Équipe · " + text.replace("{name}", employee.name))
	var found: bool = false
	for day: int in 150:
		for line: String in _company.end_day(day, day * 1440).lines:
			for start: String in expected:
				if line.begins_with(start):
					found = true
	assert_true(found, "En 150 jours, au moins un événement d'équipe arrive.")


func test_new_quirks_have_their_own_team_events() -> void:
	var poet: Employee = _company.staff.add_special("Lou Alexandrin", &"intern", &"prompt_poet", 3000, 0)
	var ids: Array[StringName] = []
	for event: TeamEvent in TeamEvents.candidates(_data.staff, _company.staff):
		ids.append(event.id)
	assert_true(ids.has(&"prompt_poet_viral"))
	assert_false(ids.has(&"vibe_coder_rollback"), "Pas de code « aux vibes » dans l'équipe.")
	var before: float = _company.reputation.value()
	assert_string_contains(_apply(&"prompt_poet_viral", poet), "Lou Alexandrin")
	assert_gt(_company.reputation.value(), before)
	for id: StringName in [&"vibe_coder_rollback", &"bench_hunter_scandal", &"pigeon_friend_courier", &"agent_standup"]:
		assert_not_null(_event(id), String(id))
