class_name SaveCodec
extends RefCounted
## Partie complète (horloge et entreprise) ⇄ dictionnaire JSON versionné.


## `world` : place dans le monde 3D, fournie par le jeu (facultative).
static func encode(company: Company, clock: GameClock, saved_at_unix: int, world: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {
		"version": SaveMigrator.CURRENT_VERSION,
		"saved_at": saved_at_unix,
		"clock": clock.to_dict(),
		"season_days": company.market.season.length_days,
		"company": ExactFloats.pack(CompanyCodec.encode(company)),
	}
	if not world.is_empty():
		out["world"] = world
	return out


## Partie relue : null avec la raison dans `errors` si la sauvegarde est refusée.
static func decode(raw: Dictionary, game_data: GameData, errors: Array[String]) -> SavedGame:
	var data: Dictionary = SaveMigrator.migrate(raw, errors)
	if data.is_empty():
		return null
	var game: SavedGame = SavedGame.new()
	game.clock = GameClock.from_dict(SaveRead.dict(data, "clock"))
	var company: Dictionary = ExactFloats.unpack(SaveRead.dict(data, "company"))
	game.company = CompanyCodec.decode(company, game_data)
	game.company.market.season = Season.new(SaveRead.int_of(data, "season_days", game_data.economy.season_days))
	game.saved_at = SaveRead.int_of(data, "saved_at")
	var world: Variant = data.get("world")
	game.world = world if world is Dictionary else {}
	return game
