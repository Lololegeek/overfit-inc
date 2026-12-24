extends GutTest
## Robots de l'atelier visibles en 3D : modèles pour chaque allure, échantillon
## par gamme, et promenade dans la rue de la partie.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")


func test_every_look_builds_a_body_with_eyes() -> void:
	for look: StringName in RobotChassis.LOOKS:
		var body: Node3D = autofree(RobotModel.build(look, Color.RED))
		var surfaces: int = 0
		for mesh: Node in body.find_children("*", "MeshInstance3D", true, false):
			surfaces += (mesh as MeshInstance3D).mesh.get_surface_count()
		assert_gt(surfaces, 2, "Corps de %s" % look)
		assert_not_null(body.get_node_or_null("Static"), "Pièces fixes de %s fusionnées" % look)
		assert_gt(RobotModel.height(look), 0.3)


func test_a_vacuum_robot_costs_few_draw_calls() -> void:
	var body: Node3D = autofree(RobotModel.build(&"wheels", Color.RED))
	assert_eq(body.find_children("*", "MeshInstance3D", true, false).size(), 1, "Un seul maillage pour l'aspirateur.")
	assert_lte((body.get_node("Static") as MeshInstance3D).mesh.get_surface_count(), 6, "Une surface par matière.")


func test_each_working_line_is_shown_within_the_limit() -> void:
	var data: GameData = GameData.load_all()
	var company: Company = Company.create(data, 5)
	company.ledger.credit(100_000_00, &"test", "test", 0)
	company.robots.design(company, "A", &"aspi", &"menage", &"gemmo_2_2b", &"q4")
	company.robots.design(company, "B", &"aspi", &"vigile", &"phee_3_mini", &"q4")
	company.robots.lines[0].units = 1
	company.robots.lines[1].units = 40
	var plan: Array[Array] = StreetRobots.shown(company.robots, data.robots)
	assert_eq(plan.size(), 2)
	assert_eq(plan[0][1], 1)
	assert_eq(int(plan[0][1]) + int(plan[1][1]), StreetRobots.MAX_VISIBLE, "Pas plus de robots que la limite.")


func test_built_robots_walk_in_the_street() -> void:
	var main: Node3D = MAIN_SCENE.instantiate() as Node3D
	main.set("show_title", false)
	add_child_autofree(main)
	await wait_physics_frames(2)
	var session: GameSession = main.get_node("GameSession") as GameSession
	var company: Company = session.company
	company.ledger.credit(10_000_00, &"test", "test", 0)
	assert_eq(session.design_robot("Robert", &"aspi", &"menage", &"gemmo_2_2b", &"q4"), "")
	company.robots.lines[0].units = 5
	company.stats.contracts_signed = 100000
	var world: WorldController = main.get_node("World") as WorldController
	world.fades = false
	(main.get_node("Garage/Interactables/FrontDoor") as Interactable).interact()
	await wait_physics_frames(5)
	var robots: StreetRobots = world.street_robots()
	assert_not_null(robots)
	assert_eq(robots.robots().size(), 2, "Une gamme de 5 robots en montre deux.")
	var start: Vector3 = robots.robots()[0].position
	await wait_physics_frames(30)
	assert_ne(robots.robots()[0].position, start, "Les robots se promènent.")
