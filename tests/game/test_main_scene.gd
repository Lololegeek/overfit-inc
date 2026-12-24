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
	assert_not_null(overlay.find_child("CareerTitle", true, false), "Le bilan affiche un titre.")
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	assert_not_null(overlay.find_child("RestartButton", true, false))


func test_title_screen_pauses_until_a_new_game_starts() -> void:
	_main.call("_open_title")
	var title: TitleScreen = _main.get_node("TitleScreen") as TitleScreen
	assert_true(title.visible)
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	(title.find_child("NewGameButton", true, false) as Button).pressed.emit()
	assert_false(title.visible)
	var prologue: PrologueDirector = _main.get_node("PrologueDirector") as PrologueDirector
	assert_true(prologue.intro().visible, "une nouvelle partie s'ouvre sur l'histoire du prologue")
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED, "le temps attend la fin de l'histoire")
	prologue.intro().choose(false)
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
	assert_not_null(overlay.find_child("CareerTitle", true, false), "Le bilan affiche un titre.")
	assert_eq(_time().speed(), TimeScale.Speed.PAUSED)
	(overlay.find_child("ContinueButton", true, false) as Button).pressed.emit()
	assert_false(overlay.visible)
	assert_eq(_time().speed(), TimeScale.Speed.X1)


func _world() -> WorldController:
	var world: WorldController = _main.get_node("World") as WorldController
	world.fades = false
	return world


## Tous les niveaux : la rue et les applis ne sont plus fermées.
func _reach_every_level() -> void:
	(_main.get_node("GameSession") as GameSession).company.stats.contracts_signed = 100000


func test_the_street_door_stays_shut_at_level_one() -> void:
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	assert_eq(world.zone(), WorldZones.GARAGE)
	assert_string_contains((_main.get_node("GameHud") as GameHud).last_toast(), "niveau 2")


func test_front_door_leads_to_the_street_and_back() -> void:
	_reach_every_level()
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	assert_eq(world.zone(), WorldZones.STREET)
	assert_false((_main.get_node("Garage") as Node3D).visible, "Le garage se cache dehors.")
	assert_gt(_player().global_position.z, 500.0)
	var door: Interactable = world.zones.street().get_node("Buildings/Building_garage/Door") as Interactable
	door.interact()
	assert_eq(world.zone(), WorldZones.GARAGE)
	assert_true((_main.get_node("Garage") as Node3D).visible)
	assert_false(world.zones.street().visible)


func test_site_for_sale_can_be_visited_but_its_pc_refuses() -> void:
	var world: WorldController = _world()
	world.enter_site(&"tower")
	assert_eq(world.zone(), WorldZones.office_zone(&"tower"))
	var office: Node3D = world.zones.office(&"tower", "")
	(office.get_node("Computer/Use") as Interactable).interact()
	assert_true(_player().is_walking(), "On ne s'assoit pas au PC d'un lieu qu'on n'a pas acheté.")
	var hud: GameHud = _main.get_node("GameHud") as GameHud
	assert_true(WorldController.PRIVATE_PC_LINES.has(hud.last_toast()))
	(office.get_node("Door/Leave") as Interactable).interact()
	assert_eq(world.zone(), WorldZones.STREET)


func test_owned_site_pc_opens_the_computer() -> void:
	var world: WorldController = _world()
	_session().company.infra.sites.append(&"coworking")
	world.enter_site(&"coworking")
	(world.zones.office(&"coworking", "").get_node("Computer/Use") as Interactable).interact()
	assert_eq(_player().state(), FirstPersonPlayer.State.SEATED)
	assert_true(_overlay().visible)


func test_street_status_shows_sites_for_sale() -> void:
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	var status: Label3D = world.zones.street().get_node("Buildings/Building_site_tower/Status") as Label3D
	assert_string_starts_with(status.text, "À VENDRE")


func test_talking_objects_say_something_funny() -> void:
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	var talk: Interactable = world.zones.street().get_node("Talks").get_child(0) as Interactable
	talk.interact()
	var lines: PackedStringArray = talk.get_meta(SceneKit.LINES_META)
	assert_true(lines.has((_main.get_node("GameHud") as GameHud).last_toast()))


func test_driving_the_car_moves_it_and_getting_out_works() -> void:
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	var car: OverfitCar = world.car()
	await wait_physics_frames(10)
	var start: Vector3 = car.global_position
	world.start_driving()
	assert_true(_player().is_driving())
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(60)
	Input.action_release(InputActions.MOVE_FORWARD)
	assert_gt(car.global_position.x - start.x, 2.0, "La voiture avance vers +x.")
	assert_almost_eq(car.global_position.y, start.y, 0.3, "La voiture reste sur la route.")
	world.stop_driving()
	assert_true(_player().is_walking())
	assert_false(car.driving)


func test_street_shop_sells_something_cheap() -> void:
	var world: WorldController = _world()
	world.open_shop(&"kebab_prompt")
	assert_true(world.shop_panel.visible)
	var before: int = _session().company.ledger.balance_cents()
	var outcome: StreetOutcome = world.shop_panel.buy(&"menu_xxl")
	assert_eq(outcome.error, "")
	assert_lt(_session().company.ledger.balance_cents(), before)
	assert_ne(world.shop_panel.last_result(), "")
	world.shop_panel.close()
	assert_true(_player().is_walking())


func test_world_place_is_saved_and_restored() -> void:
	_reach_every_level()
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	var car: OverfitCar = world.car()
	car.position += Vector3(6.0, 0.0, 0.0)
	car.set_dents(2)
	_player().teleport(world.zones.street_point(Vector3(3.0, 0.05, 5.0)), 0.7)
	var saved: Dictionary = world.capture_state()
	_interactable_in_street_garage_door(world).interact()
	assert_eq(world.zone(), WorldZones.GARAGE)
	car.position -= Vector3(6.0, 0.0, 0.0)
	car.set_dents(0)
	world.restore_state(saved)
	assert_eq(world.zone(), WorldZones.STREET)
	assert_almost_eq(_player().global_position.z, world.zones.street_point(Vector3(3.0, 0.05, 5.0)).z, 0.01)
	assert_eq(car.dents, 2)
	assert_almost_eq(car.position.x, world.zones.data.street.car_position.x + 6.0, 0.01)


func test_unknown_zone_restores_to_the_garage() -> void:
	var world: WorldController = _world()
	_interactable("FrontDoor").interact()
	world.restore_state({"zone": "office:nulle_part"})
	assert_eq(world.zone(), WorldZones.GARAGE)


func _interactable_in_street_garage_door(world: WorldController) -> Interactable:
	return world.zones.street().get_node("Buildings/Building_garage/Door") as Interactable


func test_a_garage_shortcut_seats_the_player_with_the_app_open() -> void:
	_reach_every_level()
	var shortcut: Interactable = AppShortcut.create(&"robofab", "Voir les robots dans RoboFab", Vector3.ZERO, Vector3.ONE)
	_main.add_child(shortcut)
	shortcut.interact()
	await wait_physics_frames(2)
	assert_true(_overlay().visible, "Le PC s'ouvre.")
	assert_true(_overlay().windows().is_open(&"robofab"), "Avec RoboFab ouvert.")
	shortcut.queue_free()
