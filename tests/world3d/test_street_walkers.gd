extends GutTest
## Passants : les couloirs restent sur les trottoirs et évitent les décors,
## un passant avance, fait demi-tour au bout de la rue et s'arrête pour
## parler quand le joueur lui barre la route ; les livreurs sprintent et
## crient sans s'arrêter.

var _world: WorldData
var _lanes: SidewalkLanes


func before_all() -> void:
	_world = WorldData.load_all()
	_lanes = SidewalkLanes.plan(_world.street, _world.people.walkers)


func test_walkers_config_is_valid() -> void:
	assert_true(_world.is_valid(), "\n".join(_world.errors()))
	assert_gt(_world.people.walkers.count, 0)


func test_lanes_are_on_the_sidewalks() -> void:
	var curb: float = _world.street.road_width * 0.5
	assert_eq(_lanes.lanes.size(), 4)
	for lane: float in _lanes.lanes:
		assert_between(absf(lane), curb + 0.3, curb + _world.street.sidewalk_width - 0.3)


func test_lamp_posts_block_their_lane_spot() -> void:
	var edge: float = _world.street.road_width * 0.5 + _world.street.sidewalk_width
	var checked: int = 0
	for spot: Vector3 in StreetLighting.lamp_spots(_world.street.placements):
		# Ceux du square ne sont sur le chemin de personne.
		if absf(spot.z) > edge:
			continue
		checked += 1
		assert_true(_lanes.blocked(spot.x, spot.z), "lampadaire en %s" % spot)
		assert_false(_lanes.blocked(spot.x + 3.0, spot.z + 30.0))
	assert_gt(checked, 10)


func test_walker_walks_turns_and_talks() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var walker: StreetWalker = StreetWalker.new()
	var spot: Vector2 = _lanes.random_spot(rng)
	walker.setup(_world.people.find(&"walker_jogger"), _lanes, spot, 1.0, 1.4, PackedStringArray(["Pardon."]),
			0.0, rng)
	add_child_autofree(walker)
	var far: Vector3 = Vector3(0, 0, 500)
	var start_x: float = walker.position.x
	for step: int in 60:
		walker.advance(1.0 / 30.0, far)
	assert_ne(walker.position.x, start_x, "Le passant doit avancer")
	walker.position.x = _lanes.x_max + 0.5
	walker.advance(1.0 / 30.0, far)
	assert_eq(walker.direction, -1.0, "Au bout de la rue, demi-tour")
	walker.advance(1.0 / 30.0, walker.position + Vector3(-0.9, 0, 0))
	assert_eq(walker.stage, StreetWalker.Stage.CHAT, "Le joueur devant lui : il s'arrête pour parler")
	assert_eq((walker.get_node("Line") as Label3D).text, "Pardon.")


func test_street_gets_its_walkers() -> void:
	var walkers: StreetWalkers = StreetWalkers.new()
	walkers.setup(_world.street, _world.people, 3)
	add_child_autofree(walkers)
	assert_eq(walkers.walkers().size(), _world.people.walkers.count + _world.people.walkers.courier.count)
	for walker: StreetWalker in walkers.walkers():
		assert_false(_lanes.blocked(walker.position.x, walker.position.z), "Personne ne naît dans un décor")


func test_couriers_sprint_and_shout_without_stopping() -> void:
	var courier: CourierDef = _world.people.walkers.courier
	assert_gt(courier.count, 0)
	var walkers: StreetWalkers = StreetWalkers.new()
	add_child_autofree(walkers)
	walkers.setup(_world.street, _world.people, 7)
	var runners: Array[StreetWalker] = []
	for walker: StreetWalker in walkers.walkers():
		if walker.rush:
			runners.append(walker)
	assert_eq(runners.size(), courier.count)
	var runner: StreetWalker = runners[0]
	assert_almost_eq(runner.speed, courier.speed, 0.001)
	var start: float = runner.position.x
	var ahead: Vector3 = Vector3(runner.position.x + runner.direction * 1.0, 1.7, runner.position.z)
	runner.advance(0.1, ahead)
	assert_eq(runner.stage, StreetWalker.Stage.WALK, "Un livreur ne s'arrête jamais")
	var label: Label3D = runner.get_node("Line") as Label3D
	assert_true(courier.shouts.has(label.text), "Il crie en doublant le joueur")
	assert_ne(runner.position.x, start, "Il continue de courir")


func test_passersby_hold_the_best_selling_gadget() -> void:
	var data: GameData = GameData.load_all()
	var company: Company = Company.create(data, 4)
	var walkers: StreetWalkers = StreetWalkers.new()
	walkers.setup(_world.street, _world.people, 3)
	add_child_autofree(walkers)
	walkers.sync_gadgets(company)
	assert_eq(walkers.carriers(), 0, "Pas de gadget vendu : mains vides.")
	var gadget: Gadget = Gadget.new()
	gadget.id = 1
	gadget.form_id = data.consumer.gadgets.forms[0].id
	gadget.sold_total = 320
	company.store.gadgets.append(gadget)
	walkers.sync_gadgets(company)
	assert_eq(walkers.carriers(), 3, "Un passant de plus tous les 150 gadgets vendus.")
	for walker: StreetWalker in walkers.walkers():
		if walker.rush:
			assert_false(walker.is_carrying(), "Les livreurs courent les mains libres.")
	gadget.sold_total = 100000
	walkers.sync_gadgets(company)
	assert_lte(walkers.carriers(), walkers.walkers().size() / 3 + 1, "Au plus un tiers des passants.")


func test_gadget_lines_name_the_gadget() -> void:
	for line: String in StreetWalkers.gadget_lines("Grelot"):
		assert_string_contains(line, "Grelot")
