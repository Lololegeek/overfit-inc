extends GutTest
## Gens qui tombent des toits : le toit choisi est devant le joueur, à bonne
## distance, et une chute va du bord du toit au trottoir puis repart.

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func test_roof_falls_are_configured() -> void:
	assert_true(_world.is_valid(), "\n".join(_world.errors()))
	assert_not_null(_world.people.falls)
	assert_gt(_world.people.falls.shouts.size(), 3)


func test_every_building_but_the_garage_has_roof_edges() -> void:
	var spots: Array[RoofFallPlan.Spot] = RoofFallPlan.spots(_world.street.buildings)
	assert_eq(spots.size(), (_world.street.buildings.size() - 1) * 2)
	for spot: RoofFallPlan.Spot in spots:
		assert_gt(spot.top.y, 2.5, "Un toit doit être en hauteur.")
		assert_almost_eq(spot.ground.y, 0.05, 0.001)


func test_chosen_roof_is_in_front_of_the_player_within_range() -> void:
	var falls: RoofFallDef = _world.people.falls
	var spots: Array[RoofFallPlan.Spot] = RoofFallPlan.spots(_world.street.buildings)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	var eye: Vector3 = Vector3(-34, 1.7, 0)
	# Regard vers le nord (-z) : les boutiques du kebab et de Kévin.
	for attempt: int in 20:
		var spot: RoofFallPlan.Spot = RoofFallPlan.choose(spots, eye, Vector3(0, 0, -1), falls, rng)
		assert_not_null(spot)
		assert_lt(spot.ground.z, eye.z, "Le toit doit être devant le joueur.")
		var distance: float = Vector2(spot.ground.x - eye.x, spot.ground.z - eye.z).length()
		assert_between(distance, falls.min_distance, falls.max_distance)
	# Regard vers le haut de la rue, au bout du monde : aucun toit.
	assert_null(RoofFallPlan.choose(spots, Vector3(200, 1.7, 0), Vector3(1, 0, 0), falls, rng))


func test_a_fall_lands_on_the_sidewalk_then_walks_away() -> void:
	var spot: RoofFallPlan.Spot = RoofFallPlan.Spot.new(Vector3(0, 9, 0), Vector3(0, 0.05, 1.6))
	var faller: RoofFaller = RoofFaller.new()
	faller.setup(_world.people.find(&"client_dev"), spot, "JE PIVOTE !", "Ça va, ça va !")
	var street: Node3D = Node3D.new()
	add_child_autofree(street)
	street.add_child(faller)
	watch_signals(faller)
	var landed: bool = false
	for frame: int in 900:
		if not is_instance_valid(faller) or faller.stage == RoofFaller.Stage.DONE:
			break
		faller.advance(1.0 / 60.0)
		if faller.stage == RoofFaller.Stage.LIE and not landed:
			landed = true
			assert_almost_eq(faller.position.distance_to(spot.ground), 0.0, 0.001)
	assert_true(landed, "Il doit atterrir sur le trottoir.")
	assert_true(not is_instance_valid(faller) or faller.is_queued_for_deletion(), "Il doit repartir puis disparaître.")
	assert_eq(street.find_children("*", "AudioStreamPlayer3D", false, false).size(), 1, "Le choc au sol s'entend.")


func test_a_fall_onto_the_parked_car_dents_it() -> void:
	var car: OverfitCar = OverfitCar.create(_world.props, Color.PURPLE)
	var street: Node3D = Node3D.new()
	add_child_autofree(street)
	street.add_child(car)
	watch_signals(car)
	var spots: Array[RoofFallPlan.Spot] = RoofFallPlan.spots(_world.street.buildings)
	assert_null(RoofFallPlan.onto(spots, Vector3(500, 1.3, 0), 13.0), "Trop loin de tout toit")
	var spot: RoofFallPlan.Spot = RoofFallPlan.Spot.new(Vector3(0, 9, -3), car.roof_point())
	var faller: RoofFaller = RoofFaller.new()
	faller.setup(_world.people.find(&"client_dev"), spot, "CHUTE !", "Pivot réussi.")
	faller.target_car = car
	street.add_child(faller)
	var lowest: float = 100.0
	for frame: int in 60 * 20:
		if not is_instance_valid(faller) or faller.stage == RoofFaller.Stage.DONE:
			break
		faller.advance(1.0 / 60.0)
		if faller.stage == RoofFaller.Stage.LIE:
			assert_almost_eq(faller.position.y, OverfitCar.ROOF_HEIGHT, 0.01, "Il reste sur le toit de la voiture")
		if faller.stage == RoofFaller.Stage.LEAVE:
			lowest = minf(lowest, faller.position.y)
	assert_eq(car.dents, 1)
	assert_signal_emitted_with_parameters(car, "dented", [1])
	assert_lt(car.get_node("Body").scale.y, 1.0, "La carrosserie est tassée")
	assert_almost_eq(lowest, RoofFaller.STREET_LEVEL, 0.01, "Il redescend sur la chaussée")
