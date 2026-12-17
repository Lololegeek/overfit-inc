extends GutTest
## Place dans le monde sauvegardée : aller-retour et relecture prudente.


func test_round_trip_keeps_player_and_car() -> void:
	var state: WorldState = WorldState.new()
	state.zone = WorldZones.STREET
	state.has_player = true
	state.player_position = Vector3(1.5, 0.05, 612.0)
	state.player_yaw = 1.2
	state.has_car = true
	state.car_position = Vector3(-4.0, 0.0, 20.0)
	state.car_yaw = -0.5
	state.car_dents = 3
	var back: WorldState = WorldState.from_dict(JSON.parse_string(JSON.stringify(state.to_dict())))
	assert_eq(back.zone, WorldZones.STREET)
	assert_true(back.has_player)
	assert_almost_eq(back.player_position.z, 612.0, 0.001)
	assert_almost_eq(back.player_yaw, 1.2, 0.001)
	assert_true(back.has_car)
	assert_eq(back.car_dents, 3)
	assert_almost_eq(back.car_yaw, -0.5, 0.001)


func test_broken_values_are_ignored() -> void:
	var back: WorldState = WorldState.from_dict({"player": {"x": "a"}, "car": {"x": 1, "y": 2}})
	assert_eq(back.zone, WorldZones.GARAGE)
	assert_false(back.has_player)
	assert_false(back.has_car)


func test_save_codec_carries_the_world() -> void:
	var data: GameData = GameData.load_all()
	var company: Company = Company.create(data, 3)
	var world: Dictionary = {"zone": "street", "car": {"x": 1.0, "y": 0.0, "z": 2.0, "yaw": 0.0, "dents": 2}}
	var raw: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(company, GameClock.new(), 0, world)))
	var errors: Array[String] = []
	var game: SavedGame = SaveCodec.decode(raw, data, errors)
	assert_eq(errors, [] as Array[String])
	assert_eq(WorldState.from_dict(game.world).car_dents, 2)
	var old: Dictionary = JSON.parse_string(JSON.stringify(SaveCodec.encode(company, GameClock.new(), 0)))
	assert_false(old.has("world"), "Sans monde, rien n'est écrit.")
	assert_eq(SaveCodec.decode(old, data, errors).world, {})
