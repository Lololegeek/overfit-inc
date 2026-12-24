extends GutTest
## État du prologue (`Prologue`) et ses données (data/prologue.json).

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_the_prologue_file_reads_cleanly() -> void:
	assert_gte(_data.prologue.size(), 6)
	assert_gte(_data.prologue.intro.size(), 2)
	assert_false(_data.prologue.outro_text.is_empty())
	var resumes: int = 0
	for step: PrologueStep in _data.prologue.steps:
		assert_true(PrologueDirector.EVENTS.has(step.done), "événement connu : %s" % step.done)
		assert_true(PrologueDirector.TARGETS.has(step.target) or step.app_target() != &"", "cible connue : %s" % step.target)
		if step.app_target() != &"":
			assert_not_null(OsApps.find(step.app_target()))
		resumes += 1 if step.resume_time else 0
	assert_eq(resumes, 1, "le temps repart une fois")


func test_a_new_game_starts_the_prologue_and_a_sandbox_does_not() -> void:
	var company: Company = Company.create(_data, 3)
	assert_true(company.prologue.is_active())
	company.enable_sandbox(0)
	assert_false(company.prologue.is_active())


func test_steps_advance_to_the_end() -> void:
	var prologue: Prologue = Prologue.new()
	assert_false(prologue.advance(2))
	assert_true(prologue.advance(2))
	assert_false(prologue.is_active())
	assert_false(prologue.skipped)


func test_the_prologue_survives_a_save_and_old_saves_skip_it() -> void:
	var company: Company = Company.create(_data, 3)
	company.prologue.step = 3
	var saved: Dictionary = CompanyCodec.encode(company)
	var loaded: Company = CompanyCodec.decode(saved, _data)
	assert_eq(loaded.prologue.step, 3)
	assert_true(loaded.prologue.is_active())
	saved.erase("prologue")
	var old: Company = CompanyCodec.decode(saved, _data)
	assert_false(old.prologue.is_active(), "une sauvegarde d'avant le prologue ne le rejoue pas")
