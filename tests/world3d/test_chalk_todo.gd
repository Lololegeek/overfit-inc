extends GutTest
## Liste à la craie du tableau du garage (`ChalkTodo`).

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_the_prologue_steps_are_ticked_off_on_the_board() -> void:
	var company: Company = Company.create(_data, 3)
	company.prologue.step = 2
	var lines: PackedStringArray = ChalkTodo.lines_of(company)
	assert_eq(ChalkTodo.title_of(company), "PROLOGUE")
	assert_eq(lines.size(), _data.prologue.size())
	assert_true(lines[0].begins_with("✓"))
	assert_true(lines[2].begins_with("→"))
	assert_true(lines[3].begins_with("·"))


func test_after_the_prologue_the_board_follows_the_goal() -> void:
	var company: Company = Company.create(_data, 3)
	company.prologue.finished = true
	var lines: PackedStringArray = ChalkTodo.lines_of(company)
	assert_eq(ChalkTodo.title_of(company), "TODO")
	assert_eq(lines[0], "→ %s" % _data.goals.at(0).title)
	assert_eq(lines[1], "→ Passer niveau 2")
	assert_true(lines.has("· Rendre la RX 6600 à Kévin"))


func test_the_writing_lies_flat_on_the_slate() -> void:
	var todo: ChalkTodo = ChalkTodo.new()
	add_child_autofree(todo)
	assert_almost_eq(todo.transform.basis.z.dot(ChalkTodo.BOARD_NORMAL), 1.0, 0.001, "face à la pièce, dans le plan de l'ardoise")
	# Le chevalet est à x -0.85 ; l'ardoise va de -1.22 à -0.45 en largeur.
	var left: float = ChalkTodo.ORIGIN.x
	assert_gt(left, -1.221)
	assert_lt(left + ChalkTodo.WIDTH_M, -0.452)


func test_sync_writes_the_lines() -> void:
	var company: Company = Company.create(_data, 3)
	var todo: ChalkTodo = ChalkTodo.new()
	add_child_autofree(todo)
	todo.sync(company)
	assert_eq(todo.title_text(), "PROLOGUE")
	assert_string_contains(todo.list_text(), _data.prologue.at(0).board)
