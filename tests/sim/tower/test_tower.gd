extends GutTest
## Le Gratte-Cloud : catalogue, chantiers dans l'ordre, effets des étages,
## réaménagement, levées de fonds inchangées et sauvegarde.

var _data: GameData
var _company: Company
var _settings: TowerSettings


func before_all() -> void:
	_data = GameData.load_all()
	_settings = _data.tower


func before_each() -> void:
	_company = Company.create(_data, 41)
	_company.goals.enabled = false
	_company.tier.index = 4
	_company.sandbox = false
	_company.ledger.credit(200_000_000_00, &"test", "test", 0)


## Le terrain se débloque au niveau 11 : on saute l'attente.
func _built(picks: Array[int]) -> void:
	for index: int in picks.size():
		_company.tower.floors.append(_settings.floors[index].options[picks[index]].id)


func test_catalog_is_complete() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_eq(_settings.size(), 8)
	var ids: Dictionary = {}
	for floor_def: TowerFloorDef in _settings.floors:
		assert_eq(floor_def.options.size(), 3, "Trois aménagements par étage.")
		for option: TowerOptionDef in floor_def.options:
			assert_false(ids.has(option.id), "%s en double" % option.id)
			ids[option.id] = true
			assert_ne(option.sign_text, "", "%s a une enseigne" % option.id)


func test_floors_cost_more_and_more() -> void:
	for index: int in range(1, _settings.size()):
		assert_gt(_settings.floors[index].price_cents, _settings.floors[index - 1].price_cents)


func test_site_needs_the_level_the_order_and_the_money() -> void:
	var first: StringName = _settings.floors[0].options[0].id
	_company.goals.enabled = true
	assert_string_contains(_company.tower.blocker(_company, 0, first), "niveau")
	_company.goals.enabled = false
	_built([0])
	assert_string_contains(_company.tower.blocker(_company, 2, _settings.floors[2].options[0].id), "bas en haut")
	assert_string_contains(_company.tower.blocker(_company, 0, first), "déjà")
	var next: StringName = _settings.floors[1].options[0].id
	assert_eq(_company.tower.blocker(_company, 1, next), "")
	_company.ledger.debit(_company.ledger.balance_cents(), &"test", "test", 0)
	assert_string_contains(_company.tower.blocker(_company, 1, next), "argent")


func test_a_site_is_paid_then_opens_on_time() -> void:
	_built([0])
	var option: TowerOptionDef = _settings.floors[1].options[1]
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.tower.start(_company, 1, option.id, 10, 0), "")
	assert_eq(before - _company.ledger.balance_cents(), _settings.floors[1].price_cents)
	assert_string_contains(_company.tower.blocker(_company, 1, _settings.floors[1].options[2].id), "Un chantier")
	var opened: TowerOptionDef = null
	var day: int = 10
	while opened == null and day < 60:
		var report: DayReport = DayReport.new()
		_company.tower.end_day(_company, day, 0, report)
		opened = report.tower_opened
		day += 1
	assert_eq(opened, option)
	assert_eq(day, 10 + _settings.floors[1].build_days)
	assert_eq(_company.tower.height(), 2)
	assert_false(_company.tower.is_building())


func test_refit_costs_less_and_closes_the_floor() -> void:
	_built([0, 0])
	assert_eq(_company.tower.price_cents(_settings, 0), roundi(_settings.floors[0].price_cents * _settings.refit_share))
	assert_eq(_company.tower.start(_company, 0, _settings.floors[0].options[2].id, 5, 0), "")
	assert_null(_company.tower.option_at(_settings, 0), "Fermé pendant les travaux.")
	assert_not_null(_company.tower.option_at(_settings, 1))
	for day: int in range(5, 5 + _settings.refit_days):
		_company.tower.end_day(_company, day, 0, DayReport.new())
	assert_eq(_company.tower.floors[0], _settings.floors[0].options[2].id)
	assert_eq(_company.tower.height(), 2)


func test_every_option_changes_something() -> void:
	for floor_def: TowerFloorDef in _settings.floors:
		for option: TowerOptionDef in floor_def.options:
			assert_true(not option.effects.is_empty(), "%s ne sert à rien" % option.id)


func test_tower_income_never_inflates_a_raise() -> void:
	var before: int = _company.investor_revenue_cents()
	_built([0, 0, 0, 0, 0, 0, 0, 0])
	assert_eq(_company.investor_revenue_cents(), before, "Les levées gardent leur taille.")


func test_save_round_trip_with_a_site_open() -> void:
	_built([1, 2])
	_company.tower.start(_company, 2, _settings.floors[2].options[0].id, 3, 0)
	var copy: Tower = Tower.create(1)
	copy.load_dict(JSON.parse_string(JSON.stringify(_company.tower.to_dict())), _settings)
	assert_eq(copy.floors, _company.tower.floors)
	assert_eq([copy.site_floor, copy.site_option, copy.site_ready_day, copy.spent_cents],
			[_company.tower.site_floor, _company.tower.site_option, _company.tower.site_ready_day, _company.tower.spent_cents])


func test_a_save_without_tower_or_with_a_broken_one_still_loads() -> void:
	var tower: Tower = Tower.create(1)
	tower.load_dict({}, _settings)
	assert_eq(tower.height(), 0)
	assert_false(tower.is_building())
	tower.load_dict({"floors": ["n_importe_quoi"], "site_floor": 6, "site_option": "zut"}, _settings)
	assert_eq(tower.height(), 0)
	assert_false(tower.is_building())
