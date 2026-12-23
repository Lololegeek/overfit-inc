extends GutTest
## Reprise d'une partie enregistrée avec la dernière version publiée
## (v0.164.3, avant robots, agents, assistants et gadgets) : elle se charge,
## la partie continue sans erreur et se réenregistre.

const OLD_SAVE: String = "res://tests/fixtures/saves/v0_164_jour12.json"
const BalanceBot: GDScript = preload("res://tests/sim/balance/balance_bot.gd")
const ConsumerBot: GDScript = preload("res://tests/sim/balance/consumer_bot.gd")

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _load() -> SavedGame:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OLD_SAVE)) as Dictionary
	var errors: Array[String] = []
	var game: SavedGame = SaveCodec.decode(raw, _data, errors)
	assert_eq(errors, [] as Array[String])
	return game


func test_old_save_loads_with_its_money_and_contracts() -> void:
	var game: SavedGame = _load()
	assert_not_null(game)
	assert_eq(game.clock.day(), 12)
	assert_gt(game.company.ledger.balance_cents(), 0)
	assert_gt(game.company.active_contracts().size(), 0, "Les contrats en cours sont gardés.")
	assert_eq(game.company.robots.lines.size(), 0)
	assert_eq(game.company.store.assistants.size(), 0)


func test_old_save_keeps_playing_with_the_new_features() -> void:
	var game: SavedGame = _load()
	var company: Company = game.company
	var bot: RefCounted = BalanceBot.new()
	var consumer: RefCounted = ConsumerBot.new()
	for day: int in range(12, 40):
		bot.call("play_day", company, day, day * 1440 + 480)
		consumer.call("play_day", company, day, day * 1440 + 500)
		var report: DayReport = company.end_day(day, (day + 1) * 1440)
		assert_false(report.bankrupt, "Pas de faillite au jour %d." % (day + 1))
	assert_gt(company.store.assistants.size(), 0, "Persona marche sur une ancienne partie.")


func test_old_save_round_trips() -> void:
	var game: SavedGame = _load()
	var raw: Dictionary = SaveCodec.encode(game.company, game.clock, 1)
	var errors: Array[String] = []
	var again: SavedGame = SaveCodec.decode(JSON.parse_string(JSON.stringify(raw)) as Dictionary, _data, errors)
	assert_eq(errors, [] as Array[String])
	assert_eq(again.company.ledger.balance_cents(), game.company.ledger.balance_cents())
