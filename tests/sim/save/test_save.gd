extends GutTest
## Sauvegarde : aller-retour JSON, reprise identique, emplacements et versions.

const TEST_DIR: String = "user://test_saves_sim"

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func after_each() -> void:
	var slots: SaveSlots = SaveSlots.new(TEST_DIR)
	for slot: int in range(1, SaveSlots.SLOT_COUNT + 1):
		slots.delete(slot)


## Une partie bien remplie : serveurs loués, prêt, contrat, mails, concurrents.
func _busy_company(seed_value: int) -> Company:
	var company: Company = Company.create(_data, seed_value)
	company.ledger.credit(30_000_00, &"test", "Mécène", 0)
	company.open_first_day(0)
	company.rent_server(&"alibubba_dragon", 0, 0)
	company.rent_server(&"nimbus_4090", 0, 0)
	company.take_loan(&"small", 0)
	company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	company.deploy(company.rentals()[1].id, &"qwan_2_5_32b", &"q4")
	for contract: Contract in company.offers():
		company.accept(contract.id, company.rentals()[1].id)
		break
	for day: int in 40:
		company.end_day(day, (day + 1) * 1440)
	return company


func _json(company: Company, clock: GameClock) -> String:
	return JSON.stringify(SaveCodec.encode(company, clock, 0), "", false, true)


func _round_trip(company: Company, clock: GameClock) -> SavedGame:
	var text: String = _json(company, clock)
	var errors: Array[String] = []
	var game: SavedGame = SaveCodec.decode(JSON.parse_string(text) as Dictionary, _data, errors)
	assert_eq(errors, [] as Array[String])
	return game


func test_round_trip_gives_back_the_same_game() -> void:
	var company: Company = _busy_company(91)
	var clock: GameClock = GameClock.at(40, 7)
	var game: SavedGame = _round_trip(company, clock)
	assert_eq(game.clock.tick(), clock.tick())
	assert_eq(_json(game.company, game.clock), _json(company, clock))
	assert_eq(game.company.rentals().size(), 2)
	assert_eq(game.company.ledger.balance_cents(), company.ledger.balance_cents())
	assert_eq(game.company.mailbox.size(), company.mailbox.size())
	assert_eq(game.company.market.news, company.market.news)


func test_a_loaded_game_continues_exactly_like_the_original() -> void:
	var company: Company = _busy_company(92)
	var clock: GameClock = GameClock.at(40, 7)
	var copy: Company = _round_trip(company, clock).company
	for day: int in range(40, 70):
		company.end_day(day, (day + 1) * 1440)
		copy.end_day(day, (day + 1) * 1440)
	assert_eq(_json(copy, clock), _json(company, clock), "Même avenir : les RNG sont sauvegardés.")


func test_slots_write_read_and_summarize() -> void:
	var slots: SaveSlots = SaveSlots.new(TEST_DIR)
	assert_eq(slots.first_empty(), 1)
	var company: Company = Company.create(_data, 3)
	assert_eq(slots.write(2, SaveCodec.encode(company, GameClock.at(4, 9), 1_700_000_000)), "")
	assert_true(slots.exists(2))
	assert_false(slots.exists(1))
	assert_string_contains(slots.summary(2, _data), "Jour 5")
	assert_eq(slots.summary(1, _data), "")
	assert_ne(slots.write(7, {}), "", "Il n'y a que trois emplacements.")
	slots.delete(2)
	assert_false(slots.exists(2))


func test_versions_are_checked() -> void:
	var errors: Array[String] = []
	assert_null(SaveCodec.decode({"company": {}}, _data, errors))
	assert_eq(errors.size(), 1)
	errors.clear()
	assert_null(SaveCodec.decode({"version": SaveMigrator.CURRENT_VERSION + 1}, _data, errors))
	assert_string_contains(errors[0], "plus récente")


func test_missing_fields_fall_back_to_a_playable_game() -> void:
	var errors: Array[String] = []
	var game: SavedGame = SaveCodec.decode({"version": 1}, _data, errors)
	assert_not_null(game)
	assert_eq(game.company.deployments().size(), 1, "Le PC du garage est toujours là.")
	assert_eq(game.company.market.rivals.size(), _data.competitors.size())


func test_a_competitor_added_by_an_update_joins_an_old_save() -> void:
	var company: Company = _busy_company(41)
	var data: Dictionary = CompanyCodec.encode(company)
	var rivals: Array = data["market"]["rivals"]
	var dropped: String = rivals.pop_back()["id"]
	var restored: Company = CompanyCodec.decode(data, _data)
	assert_eq(restored.market.rivals.size(), _data.competitors.size(), "Le nouveau concurrent rejoint la vieille partie.")
	var ids: Array[StringName] = []
	for npc: NpcCompany in restored.market.rivals:
		ids.append(npc.def.id)
	assert_true(ids.has(StringName(dropped)))


func test_floats_survive_json_bit_for_bit() -> void:
	var values: Array = [91.31075668334961, 0.1 + 0.2, -3.5e-12, 14.950000000000001]
	var text: String = JSON.stringify(ExactFloats.pack({"v": values}))
	var back: Dictionary = ExactFloats.unpack(JSON.parse_string(text))
	assert_eq(back["v"], values)


func test_lab_models_and_the_run_in_progress_survive_a_save() -> void:
	var company: Company = _busy_company(93)
	company.ledger.credit(500_000_00, &"test", "Mécène", 0)
	var plan: TrainingPlan = TrainingPlan.new()
	plan.base_model_id = &"qwan_2_5_7b"
	plan.tokens_t = 0.01
	plan.recipe_id = &"curated"
	plan.focus_id = &"code"
	plan.cluster_id = &"alibubba_used"
	assert_eq(company.lab.start(plan, company, 0, 0), "")
	for day: int in 5:
		company.end_day(day, (day + 1) * 1440)
		if not company.lab.is_busy():
			break
	assert_eq(company.lab.models.size(), 1)
	assert_eq(company.deploy(Company.HOME_DEPLOYMENT, company.lab.models[0].id, &"q4"), "")
	var bigger: TrainingPlan = TrainingPlan.from_dict(plan.to_dict())
	bigger.tokens_t = 1.0
	assert_eq(company.lab.start(bigger, company, 5, 6 * 1440), "")
	var clock: GameClock = GameClock.at(6, 0)
	var copy: Company = _round_trip(company, clock).company
	assert_eq(_json(copy, clock), _json(company, clock))
	assert_true(copy.lab.is_busy())
	assert_eq(copy.lab.models[0].skill_bonus(&"code"), company.lab.models[0].skill_bonus(&"code"))
	for day: int in range(6, 30):
		company.end_day(day, (day + 1) * 1440)
		copy.end_day(day, (day + 1) * 1440)
	assert_eq(_json(copy, clock), _json(company, clock), "Le labo reprend exactement là où il était.")
