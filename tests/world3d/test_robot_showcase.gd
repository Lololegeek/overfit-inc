extends GutTest
## Vitrine des robots sur l'établi du garage : vide sans gamme, un modèle par
## gamme (deux au plus), mise à jour quand une gamme est créée.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _company() -> Company:
	var company: Company = Company.create(_data, 5)
	company.open_first_day(0)
	return company


func test_nothing_shown_without_robots() -> void:
	var showcase: RobotShowcase = autofree(RobotShowcase.new())
	showcase.sync(_company())
	assert_eq(showcase.get_child_count(), 0)


func test_one_model_per_line_and_a_sign() -> void:
	var company: Company = _company()
	var line: RobotLine = RobotLine.new()
	line.id = 1
	line.name = "Aspirator Prime"
	line.chassis_id = _data.robots.chassis[0].id
	line.units = 4
	company.robots.lines.append(line)
	var showcase: RobotShowcase = autofree(RobotShowcase.new())
	showcase.sync(company)
	assert_eq(showcase.shown(), 1)
	assert_not_null(showcase.get_node("Sign"))
	var second: RobotLine = RobotLine.new()
	second.id = 2
	second.name = "Chien-Chien"
	second.chassis_id = _data.robots.chassis[1].id
	company.robots.lines.append(second)
	showcase.sync(company)
	assert_eq(showcase.shown(), 2, "La vitrine suit les nouvelles gammes.")
