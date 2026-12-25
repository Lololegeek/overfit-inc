extends GutTest
## Les gens réagissent à ce que le joueur leur fait : ils se tournent vers lui,
## s'énervent quand on insiste, puis reprennent ce qu'ils faisaient.

const STEP: float = 1.0 / 30.0

var _world: WorldData


func before_all() -> void:
	_world = WorldData.load_all()


func _clerk() -> Reactive:
	var person: PersonDef = PersonDef.new()
	person.look = &"kebab_chef"
	var parent: Node3D = Node3D.new()
	add_child_autofree(parent)
	PersonBuilder.place_all(parent, [person] as Array[PersonDef], _world.people)
	return parent.find_child("Reactive", true, false) as Reactive


func _run(someone: Reactive, seconds: float) -> void:
	for step: int in int(seconds / STEP):
		someone.advance(STEP)


func test_reactions_are_valid_and_complete() -> void:
	assert_true(_world.is_valid(), "\n".join(_world.errors()))
	for family: StringName in ReactionCatalog.FAMILIES:
		for kind: StringName in ReactionCatalog.KINDS:
			assert_not_null(_world.people.reactions.find(family, kind, 0), "%s / %s" % [family, kind])
	assert_gt(_world.people.reactions.steps_of(&"person", &"finger"), 2, "ça monte")


func test_a_clerk_turns_answers_and_goes_back_to_work() -> void:
	var clerk: Reactive = _clerk()
	var body: Node3D = clerk.get_parent_node_3d()
	assert_true(clerk.react(&"finger", Vector3(3, 1.6, 0)))
	assert_false(clerk.spoken().is_empty())
	assert_false(clerk.react(&"touch", Vector3(3, 1.6, 0)), "il finit d'abord sa phrase")
	_run(clerk, 1.0)
	assert_almost_eq(body.rotation.y, PI / 2.0, 0.1, "tourné vers le joueur")
	_run(clerk, 6.0)
	assert_false(clerk.is_busy())
	assert_eq(clerk.spoken(), "")
	assert_almost_eq(body.rotation.y, 0.0, 0.02, "il reprend son poste")


func test_insisting_climbs_and_they_give_it_back() -> void:
	var clerk: Reactive = _clerk()
	var gestures: Array[StringName] = []
	for time: int in 3:
		clerk.react(&"finger", Vector3(0, 1.6, 2))
		gestures.append(clerk.current.gesture)
		_run(clerk, 6.0)
	assert_eq(gestures[0], &"")
	assert_eq(gestures[1], &"finger", "la deuxième fois, il le rend")


func test_touching_the_right_place() -> void:
	var clerk: Reactive = _clerk()
	await wait_process_frames(3)
	var head: Vector3 = clerk.head_point()
	assert_between(head.y, 1.55, 1.9)
	assert_eq(clerk.zone(head + Vector3(0, 0.02, 0.12)), &"nose")
	assert_eq(clerk.zone(head + Vector3(0, 0.13, 0)), &"head")
	assert_eq(clerk.zone(Vector3(0, 1.25, 0.12)), &"body")
	assert_eq(clerk.zone(Vector3(0, 1.25, 0.6)), &"")


func test_a_raised_finger_is_really_raised() -> void:
	var clerk: Reactive = _clerk()
	var skeleton: Skeleton3D = clerk.get_parent().find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for time: int in 2:
		clerk.react(&"finger", Vector3(0, 1.6, 2))
		if time == 0:
			_run(clerk, 5.0)
	assert_not_null(clerk._gesture)
	_run(clerk, 1.0)
	var seen: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	clerk._gesture.modification_processed.connect(func() -> void:
		for index: int in 3:
			seen[index] = skeleton.get_bone_global_pose(skeleton.find_bone(["hand_l", "middle_04_leaf_l", "index_04_leaf_l"][index])).origin)
	await wait_process_frames(4)
	assert_gt(seen[0].y, 1.15, "la main est levée")
	assert_gt(seen[0].z, 0.2, "devant lui")
	assert_gt(seen[1].y, seen[0].y + 0.15, "le majeur est dressé")
	assert_lt(seen[2].y, seen[1].y - 0.05, "l'index est replié")


func test_a_slapped_walker_falls_then_a_scared_one_runs() -> void:
	var walkers: StreetWalkers = StreetWalkers.new()
	add_child_autofree(walkers)
	walkers.setup(_world.street, _world.people, 3)
	walkers.set_process(false)
	var walker: StreetWalker = walkers.walkers()[0]
	var player: Vector3 = walker.position + Vector3(0.6, 1.6, 0)
	var spot: Vector3 = walker.position
	for time: int in 2:
		assert_true(walker.reactive.react(&"slap", player))
		assert_eq(walker.reactive.current.stunt, &"fall")
		walker.advance(STEP, player)
		assert_eq(walker.stage, StreetWalker.Stage.REACT)
		assert_eq(walker.position, spot, "par terre, il n'avance plus")
		_run(walker.reactive, 6.0)
	walker.reactive.react(&"slap", player)
	walker.advance(STEP, player)
	_run(walker.reactive, 2.5)
	for step: int in 60:
		walker.advance(STEP, player)
	assert_eq(walker.stage, StreetWalker.Stage.FLEE)
	assert_gt(walker.position.distance_to(spot), 4.0, "il détale")
	for step: int in 200:
		walker.advance(STEP, player)
	assert_ne(walker.stage, StreetWalker.Stage.FLEE, "puis il se calme")


func test_a_robot_spins_and_stays_level() -> void:
	var robots: GarageRobots = GarageRobots.new()
	var robot: GarageRobot = GarageRobot.new()
	add_child_autofree(robots)
	robot.setup(GameData.load_all().robots.chassis[0], GarageRobots.LOOP, 0, 0.4)
	robot.make_reactive(_world.people.reactions)
	robots.add_child(robot)
	var height: float = robot.position.y
	assert_eq(robot.reactive.zone(robot.global_position + Vector3(0, 0.3, 0.1)), &"body")
	assert_true(robot.reactive.react(&"wave", Vector3(0, 1.6, 5)))
	_run(robot.reactive, 5.0)
	assert_eq(robot.position.y, height)
	assert_eq(robot.spoken(), "")
