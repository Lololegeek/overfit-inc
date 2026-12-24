extends GutTest
## Le prologue d'une nouvelle partie, joué dans la vraie scène (`PrologueDirector`).

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	_director().min_step_seconds = 0.0
	(_main.get_node("World") as WorldController).fades = false


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _director() -> PrologueDirector:
	return _main.get_node("PrologueDirector") as PrologueDirector


func _session() -> GameSession:
	return _main.get_node("GameSession") as GameSession


func _time() -> GameTime:
	return _main.get_node("GameTime") as GameTime


func _overlay() -> ComputerOverlay:
	return _main.get_node("ComputerOverlay") as ComputerOverlay


func _step_id() -> StringName:
	var step: PrologueStep = _director().current_step()
	return step.id if step != null else &""


func _start() -> void:
	_director().begin()
	_director().intro().choose(true)
	await wait_process_frames(2)


func test_a_new_game_opens_on_the_story_with_time_paused() -> void:
	_director().begin()
	assert_true(_director().intro().visible)
	assert_true(_director().is_blocking())
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	assert_eq(_director().intro().line_texts(), _session().data.prologue.intro)
	_director().intro().choose(true)
	await wait_process_frames(2)
	assert_true(_director().is_running())
	assert_true(_director().card().visible)
	assert_eq(_director().card().title_text(), _session().data.prologue.at(0).title)
	assert_true(_director().marker().visible, "la flèche montre le tableau")


func test_the_whole_prologue_plays_through() -> void:
	await _start()
	_director().notify(&"looked_at_board")
	await wait_process_frames(3)
	assert_eq(_step_id(), &"computer")
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()
	await wait_process_frames(3)
	assert_eq(_step_id(), &"mail")
	assert_true(_overlay().icons().icon_of(OsApps.MAIL).is_hinted(), "l'icône Mail est mise en avant")
	assert_false(_director().marker().visible, "pas de flèche 3D au PC")
	assert_true(_director().card().visible)
	_overlay().open_app(OsApps.MAIL)
	await wait_process_frames(3)
	assert_eq(_step_id(), &"model")
	assert_true(_overlay().icons().icon_of(OsApps.GPU_MANAGER).is_hinted())
	assert_false(_overlay().icons().icon_of(OsApps.MAIL).is_hinted())
	assert_eq(_session().deploy(Company.HOME_DEPLOYMENT, &"lama_3_1_8b", &"q4"), "")
	await wait_process_frames(3)
	assert_eq(_step_id(), &"contract")
	var signed: bool = false
	for offer: Contract in _session().company.offers():
		if _session().accept(offer.id, Company.HOME_DEPLOYMENT).is_empty():
			signed = true
			break
	assert_true(signed, "une offre passe sur la RX 6600")
	await wait_process_frames(3)
	assert_eq(_step_id(), &"stand")
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED, "le temps attend encore")
	assert_true(CompanyLevel.has(_session().company, &"street"), "niveau 2 : la rue")
	_overlay().stand_up_requested.emit()
	await wait_process_frames(3)
	assert_eq(_step_id(), &"street")
	assert_eq(_time().speed(), TimeScale.Speed.X1, "le temps repart")
	var player: FirstPersonPlayer = _main.get_node("Player") as FirstPersonPlayer
	for frame: int in 120:
		if player.is_walking():
			break
		await wait_process_frames(1)
	(_main.get_node("Garage/Interactables/FrontDoor") as Interactable).interact()
	await wait_process_frames(3)
	assert_eq((_main.get_node("World") as WorldController).zone(), WorldZones.STREET, (_main.get_node("GameHud") as GameHud).last_toast())
	assert_eq(_step_id(), &"night")
	await wait_process_frames(2)
	assert_true(_director().marker().visible, "dans la rue, la flèche montre la porte du garage")
	_time().skip_to(7)
	await wait_process_frames(3)
	assert_false(_session().company.prologue.is_active())
	assert_true(_director().card().is_outro())
	assert_false(_director().is_running())


func test_steps_can_be_done_ahead_of_time() -> void:
	await _start()
	_session().deploy(Company.HOME_DEPLOYMENT, &"lama_3_1_8b", &"q4")
	_director().notify(&"looked_at_board")
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()
	_overlay().open_app(OsApps.MAIL)
	for frame: int in 8:
		await wait_process_frames(1)
	assert_eq(_step_id(), &"contract", "le modèle déjà lancé compte")


func test_the_prologue_can_be_skipped_from_the_story() -> void:
	_director().begin()
	_director().intro().choose(false)
	await wait_process_frames(2)
	assert_false(_session().company.prologue.is_active())
	assert_true(_session().company.prologue.skipped)
	assert_eq(_time().speed(), TimeScale.Speed.X1)
	assert_false(_director().card().visible)


func test_the_pause_menu_offers_to_skip_it() -> void:
	await _start()
	var pause: PauseMenu = _main.get_node("PauseMenu") as PauseMenu
	Input.action_press(InputActions.PAUSE_MENU)
	await wait_process_frames(2)
	Input.action_release(InputActions.PAUSE_MENU)
	var skip_button: Button = pause.find_child("SkipPrologueButton", true, false) as Button
	assert_not_null(skip_button)
	if pause.is_open():
		assert_true(skip_button.visible)
		skip_button.pressed.emit()
		await wait_process_frames(2)
		assert_false(_session().company.prologue.is_active())


func test_the_board_lists_the_prologue_as_it_goes() -> void:
	await _start()
	var todo: ChalkTodo = (_main.get_node("World") as WorldController).chalk_todo()
	assert_eq(todo.title_text(), "PROLOGUE")
	_director().notify(&"looked_at_board")
	await wait_process_frames(3)
	assert_true(todo.list_text().begins_with("✓"))


func test_a_loaded_old_game_has_no_prologue() -> void:
	_session().company.prologue.finished = true
	_director().begin()
	assert_false(_director().intro().visible)
	assert_false(_director().is_running())


func test_the_goal_hides_on_the_hud_while_the_card_guides() -> void:
	await _start()
	var card: HudCompanyCard = _main.find_child("CompanyCard", true, false) as HudCompanyCard
	assert_false((card.get_node("Goal") as Control).is_visible_in_tree() if card.has_node("Goal") else card.find_child("Goal", true, false).visible)
	_director().skip()
	assert_true((card.find_child("Goal", true, false) as Control).visible)
