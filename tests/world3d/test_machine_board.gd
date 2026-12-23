extends GutTest
## Écran de bord du garage : éteint au début, puis les agents, assistants,
## gadgets et robots en direct.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_board_stays_off_until_a_first_machine() -> void:
	var company: Company = Company.create(_data, 6)
	var board: MachineBoard = autofree(MachineBoard.new())
	board.sync(company)
	assert_false(board.shown())


func test_board_lists_robots_and_waits_for_the_rest() -> void:
	var company: Company = Company.create(_data, 6)
	var line: RobotLine = RobotLine.new()
	line.id = 1
	line.name = "Aspi"
	line.chassis_id = _data.robots.chassis[0].id
	line.units = 1240
	company.robots.lines.append(line)
	company.robots._next_id = 2
	var board: MachineBoard = autofree(MachineBoard.new())
	board.sync(company)
	assert_true(board.shown())
	assert_eq(board.line_text(&"robots"), "1 240 au travail")
	assert_eq(board.line_text(&"assistants"), "pas encore")
	line.units = 3
	board.sync(company)
	assert_eq(board.line_text(&"robots"), "3 au travail", "L'écran suit les chiffres.")
