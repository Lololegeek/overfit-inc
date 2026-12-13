extends GutTest
## Pigeons : ils quittent les décors fixes pour vivre dans leur volée,
## s'envolent quand le joueur approche (et peuvent emporter son kebab), puis
## reviennent se poser.

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func _flock() -> PigeonFlock:
	var flock: PigeonFlock = PigeonFlock.new()
	flock.setup(PigeonFlock.take_pigeons(_world.street.placements), _world.props, 5)
	add_child_autofree(flock)
	return flock


func test_pigeons_leave_the_static_decor() -> void:
	var birds: Array[Placement] = PigeonFlock.take_pigeons(_world.street.placements)
	assert_gte(birds.size(), 6)
	assert_eq(PigeonFlock.without_pigeons(_world.street.placements).size(),
			_world.street.placements.size() - birds.size())
	assert_eq(_flock().pigeons().size(), birds.size())


func test_pigeons_scatter_carry_the_snack_and_come_back() -> void:
	var flock: PigeonFlock = _flock()
	watch_signals(flock)
	flock.advance(0.1, Vector3(500, 1.7, 0))
	assert_signal_not_emitted(flock, "scattered")
	var first: PigeonFlock.Pigeon = flock.pigeons()[0]
	flock.advance(0.1, first.home + Vector3(1.0, 1.7, 0))
	assert_signal_emitted(flock, "scattered")
	assert_eq(first.stage, PigeonFlock.Stage.FLY)
	assert_gt(first.node.position.y, first.home.y, "Il prend son envol")
	assert_true(flock.carry_snack(), "Un pigeon en vol emporte le kebab")
	for step: int in 400:
		flock.advance(0.1, Vector3(500, 1.7, 0))
	assert_eq(first.stage, PigeonFlock.Stage.PECK, "Il revient se poser")
	assert_true(first.node.visible)
	assert_almost_eq(first.node.position.distance_to(first.home), 0.0, PigeonFlock.HOP_HEIGHT + 0.001)
