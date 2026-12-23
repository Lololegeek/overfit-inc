extends GutTest
## Robots qui font leur ronde dans le garage : un par gamme mobile, deux au
## plus, pas de bras fixe, et ils avancent.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _line(id: int, chassis_id: StringName, units: int) -> RobotLine:
	var line: RobotLine = RobotLine.new()
	line.id = id
	line.name = "Gamme %d" % id
	line.chassis_id = chassis_id
	line.units = units
	return line


func test_roaming_robots_follow_the_workshop() -> void:
	var company: Company = Company.create(_data, 9)
	var robots: GarageRobots = autofree(GarageRobots.new())
	robots.sync(company)
	assert_eq(robots.robots().size(), 0, "Garage vide sans robots.")
	company.robots.lines.append(_line(1, &"bras", 4))
	robots.sync(company)
	assert_eq(robots.robots().size(), 0, "Le bras d'usine reste à l'usine.")
	company.robots.lines.append(_line(2, &"aspi", 3))
	company.robots.lines.append(_line(3, &"drone", 2))
	company.robots.lines.append(_line(4, &"chien", 2))
	robots.sync(company)
	assert_eq(robots.robots().size(), GarageRobots.MAX_VISIBLE)


func test_a_robot_moves_along_its_round() -> void:
	var robot: GarageRobot = autofree(GarageRobot.new())
	robot.setup(_data.robots.find_chassis(&"aspi"), GarageRobots.LOOP, 0, 0.35)
	var start: Vector3 = robot.position
	for i: int in 30:
		robot.advance(0.1)
	assert_gt(robot.position.distance_to(start), 0.5, "Le robot a roulé.")
	var drone: GarageRobot = autofree(GarageRobot.new())
	drone.setup(_data.robots.find_chassis(&"drone"), GarageRobots.LOOP, 0, 0.9)
	drone.advance(0.5)
	assert_almost_eq(drone.position.y, GarageRobot.DRONE_ALTITUDE, 0.2, "Le drone vole sous le plafond.")


func test_a_robot_stops_to_talk_when_the_player_is_close() -> void:
	var robot: GarageRobot = autofree(GarageRobot.new())
	robot.setup(_data.robots.find_chassis(&"chien"), GarageRobots.LOOP, 0, 0.5, "Médor", _data.robots.chatter)
	robot.advance(0.1, robot.position + Vector3(5, 0, 0))
	assert_eq(robot.spoken(), "", "Silence de loin.")
	var before: Vector3 = robot.position
	robot.advance(0.1, robot.position + Vector3(0.5, 0, 0))
	assert_string_starts_with(robot.spoken(), "« Médor » : ")
	robot.advance(0.5, robot.position + Vector3(0.5, 0, 0))
	assert_eq(robot.position, before, "Il s'arrête pour parler.")
