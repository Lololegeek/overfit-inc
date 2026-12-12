extends GutTest
## Intégration : la scène de jeu complète réagit aux interactions du garage.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _time() -> GameTime:
	return _main.get_node("GameTime") as GameTime


func _player() -> FirstPersonPlayer:
	return _main.get_node("Player") as FirstPersonPlayer


func _interactable(node_name: String) -> Interactable:
	return _main.get_node("Garage/Interactables/" + node_name) as Interactable


func test_sleeping_in_bed_skips_to_next_morning() -> void:
	_interactable("Bed").interact()
	await wait_until(func() -> bool: return _player().is_walking() and _time().clock.day() == 1, 5.0)
	assert_eq(_time().clock.day(), 1)
	assert_eq(_time().clock.hour(), 7)


func test_using_the_computer_seats_the_player_then_stands_up() -> void:
	_interactable("Computer").interact()
	assert_eq(_player().state(), FirstPersonPlayer.State.SEATED)
	assert_true((_main.get_node("ComputerOverlay") as ComputerOverlay).visible)
	var escape: InputEventAction = InputEventAction.new()
	escape.action = InputActions.PAUSE_MENU
	escape.pressed = true
	_main._unhandled_input(escape)
	await wait_until(func() -> bool: return _player().is_walking(), 3.0)
	assert_true(_player().is_walking())
	assert_false((_main.get_node("ComputerOverlay") as ComputerOverlay).visible)


func test_flavor_interaction_shows_a_message() -> void:
	_interactable("PowerBox").interact()
	var hud: GameHud = _main.get_node("GameHud") as GameHud
	assert_true(InteractionMessages.LINES[&"power_box"].has(hud.last_toast()))


func test_player_cannot_walk_through_walls() -> void:
	var player: FirstPersonPlayer = _player()
	player.global_position = Vector3(0.0, 0.05, -3.0)
	player.velocity = Vector3(0.0, 0.0, -20.0)
	await wait_physics_frames(10)
	assert_gt(player.global_position.z, -3.5, "Le mur du fond doit arrêter le joueur.")


func _session() -> GameSession:
	return _main.get_node("GameSession") as GameSession


func _overlay() -> ComputerOverlay:
	return _main.get_node("ComputerOverlay") as ComputerOverlay


func _buttons_in(root: Node, text_prefix: String) -> Array[Button]:
	var result: Array[Button] = []
	for node: Node in root.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.text.begins_with(text_prefix):
			result.append(button)
	return result


func test_session_starts_with_cash_and_offers() -> void:
	assert_true(_session().is_ready())
	assert_gt(_session().company.offers().size(), 0)
	var hud: GameHud = _main.get_node("GameHud") as GameHud
	assert_eq(hud.cash_text(), Money.format(_session().data.economy.starting_cash_cents))
	assert_eq(hud.goal_text(), _session().data.goals.at(0).title)


func test_deploy_and_accept_from_the_computer_screen() -> void:
	_interactable("Computer").interact()
	_overlay().open_app(OsApps.GPU_MANAGER)
	_buttons_in(_overlay(), "Déployer")[0].pressed.emit()
	assert_true(_session().company.find_deployment(Company.HOME_DEPLOYMENT).is_serving())

	_overlay().open_app(OsApps.CLIENT_HUB)
	var offers_before: int = _session().company.offers().size()
	_buttons_in(_overlay(), "Accepter")[0].pressed.emit()
	assert_eq(_session().company.active_contracts().size(), 1)
	assert_eq(_session().company.offers().size(), offers_before - 1)
	await wait_process_frames(1)
	assert_eq(_buttons_in(_overlay(), "Résilier").size(), 1, "La page se reconstruit avec le contrat en cours.")


func test_sleeping_closes_the_day_and_pays_the_rent() -> void:
	var balance: int = _session().company.ledger.balance_cents()
	_interactable("Bed").interact()
	await wait_until(func() -> bool: return _session().last_report != null, 5.0)
	assert_eq(_session().last_report.day, 0)
	assert_eq(_session().company.ledger.balance_cents(), balance - _session().company.daily_costs_cents())


func test_bankruptcy_shows_the_game_over_screen_and_pauses_time() -> void:
	var report: DayReport = DayReport.new()
	report.bankrupt = true
	_session().bankrupted.emit(report)
	var overlay: GameOverOverlay = _main.get_node("GameOverOverlay") as GameOverOverlay
	assert_true(overlay.visible)
	assert_string_contains(overlay.summary_text(), "Overfit Inc.")
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	assert_not_null(overlay.find_child("RestartButton", true, false))


func test_title_screen_pauses_until_a_new_game_starts() -> void:
	_main.call("_open_title")
	var title: TitleScreen = _main.get_node("TitleScreen") as TitleScreen
	assert_true(title.visible)
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	(title.find_child("NewGameButton", true, false) as Button).pressed.emit()
	assert_false(title.visible)
	assert_eq(_time().speed(), TimeScale.Speed.X1)


func test_title_screen_starts_a_sandbox_game() -> void:
	_main.call("_open_title")
	var title: TitleScreen = _main.get_node("TitleScreen") as TitleScreen
	(title.find_child("SandboxButton", true, false) as Button).pressed.emit()
	assert_false(title.visible)
	assert_true(_session().company.sandbox)
	assert_eq(_session().company.ledger.balance_cents(), Company.SANDBOX_CASH_CENTS)
	assert_eq((_main.get_node("GameHud") as GameHud).cash_text(), "∞  Sandbox")
	assert_eq(_time().speed(), TimeScale.Speed.X1)


func test_victory_screen_lets_the_player_continue() -> void:
	var goal: GoalDef = _session().data.goals.at(_session().data.goals.size() - 1)
	_session().won.emit(goal)
	var overlay: VictoryOverlay = _main.get_node("VictoryOverlay") as VictoryOverlay
	assert_true(overlay.visible)
	assert_string_contains(overlay.summary_text(), "Overfit Inc.")
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	(overlay.find_child("ContinueButton", true, false) as Button).pressed.emit()
	assert_false(overlay.visible)
	assert_eq(_time().speed(), TimeScale.Speed.X1)
