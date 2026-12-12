extends GutTest
## Critère du M1 : même seed + mêmes actions = même partie, y compris après
## une sauvegarde et un rechargement en cours de route.

const DAYS: int = 5

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()
	assert_true(_data.is_valid())


## État minimal de partie : horloge, aléatoire, trésorerie.
class Session:
	var clock: GameClock = GameClock.at(0, 8)
	var rng: RngService
	var ledger: Ledger = Ledger.new(500_000)

	func _init(seed_value: int) -> void:
		rng = RngService.new(seed_value)

	func to_dict() -> Dictionary:
		return {"clock": clock.to_dict(), "rng": rng.to_dict(), "ledger": ledger.to_dict()}

	static func from_dict(data: Dictionary) -> Session:
		var session: Session = Session.new(0)
		session.clock = GameClock.from_dict(data["clock"])
		session.rng = RngService.from_dict(data["rng"])
		session.ledger = Ledger.from_dict(data["ledger"])
		return session


## Une heure de jeu : un client fait évaluer un modèle au hasard et paie selon le score.
func _simulate_hours(session: Session, hours: int) -> void:
	var models: Array[ModelSpec] = _data.models.all()
	var benches: Array[BenchDef] = _data.benches.all()
	var quant: Quantization = _data.quantizations.find(&"q4")
	for hour: int in hours:
		var model: ModelSpec = models[session.rng.next_int_range(0, models.size() - 1)]
		var bench: BenchDef = benches[session.rng.next_int_range(0, benches.size() - 1)]
		var score: float = BenchScore.evaluate(model, quant, bench, _data.scaling, session.rng)
		session.ledger.credit(int(score * 100.0) + 1, &"contract", "%s / %s" % [model.name, bench.name], session.clock.tick())
		if session.rng.chance(0.2):
			session.ledger.debit(1_500, &"incident", "Panne", session.clock.tick())
		session.clock.advance(GameClock.TICKS_PER_HOUR)


func _run(seed_value: int) -> String:
	var session: Session = Session.new(seed_value)
	_simulate_hours(session, DAYS * GameClock.HOURS_PER_DAY)
	return JSON.stringify(session.to_dict())


func test_same_seed_gives_identical_game() -> void:
	assert_eq(_run(2026), _run(2026))


func test_different_seed_gives_a_different_game() -> void:
	assert_ne(_run(2026), _run(2027))


func test_save_and_reload_midway_gives_identical_game() -> void:
	var uninterrupted: String = _run(77)
	var session: Session = Session.new(77)
	@warning_ignore("integer_division")
	var half: int = DAYS * GameClock.HOURS_PER_DAY / 2
	_simulate_hours(session, half)
	var reloaded: Session = Session.from_dict(JSON.parse_string(JSON.stringify(session.to_dict())))
	_simulate_hours(reloaded, DAYS * GameClock.HOURS_PER_DAY - half)
	assert_eq(JSON.stringify(reloaded.to_dict()), uninterrupted)
