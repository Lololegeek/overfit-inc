extends GutTest
## Intégration : le bureau Overfit OS du PC (icônes, fenêtres, barre des tâches,
## menu Démarrer) dans la scène de jeu complète.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _overlay() -> ComputerOverlay:
	return _main.get_node("ComputerOverlay") as ComputerOverlay


func _windows() -> WindowManager:
	return _overlay().windows()


func _player() -> FirstPersonPlayer:
	return _main.get_node("Player") as FirstPersonPlayer


func test_desktop_starts_empty_with_one_icon_per_app() -> void:
	assert_true(_overlay().visible)
	assert_eq(_windows().open_apps().size(), 0)
	for app: OsApp in OsApps.all():
		assert_not_null(_overlay().icons().icon_of(app.id), "Icône manquante : %s" % app.id)


func test_a_new_game_desktop_only_shows_the_first_apps() -> void:
	var icons: DesktopIcons = _overlay().icons()
	assert_true(icons.icon_of(OsApps.CLIENT_HUB).visible)
	assert_false(icons.icon_of(OsApps.ROBOFAB).visible, "RoboFab arrive plus tard")
	assert_string_contains(_overlay().start_menu().upcoming_text(), "arriveront")


func test_an_arriving_app_is_tagged_new_until_opened() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	session.company.goals.completed = 1
	session.changed.emit()
	var icon: DesktopIcon = _overlay().icons().icon_of(OsApps.CLOUD_SHOP)
	assert_true(icon.visible)
	assert_true(icon.is_new(), "étiquette NOUVEAU")
	_overlay().open_app(OsApps.CLOUD_SHOP)
	assert_false(icon.is_new())


func test_clienthub_sends_a_new_player_to_gpu_manager_first() -> void:
	var window: OsWindow = _overlay().open_app(OsApps.CLIENT_HUB)
	await wait_process_frames(2)
	var open: Button = window.find_child("OpenGpuManager", true, false) as Button
	assert_not_null(open, "sans modèle lancé, ClientHub dit d'aller dans GPU Manager")
	open.pressed.emit()
	assert_has(_windows().open_apps(), OsApps.GPU_MANAGER)


func test_double_click_on_an_icon_opens_its_window() -> void:
	_overlay().icons().icon_of(OsApps.BANK).activate()
	assert_true(_windows().is_open(OsApps.BANK))
	assert_eq(_windows().active_app(), OsApps.BANK)
	assert_not_null(_overlay().taskbar().button_of(OsApps.BANK), "La barre des tâches montre l'application.")


func test_a_second_click_on_a_selected_icon_opens_it() -> void:
	var icon: DesktopIcon = _overlay().icons().icon_of(OsApps.GOALS)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	icon._gui_input(click)
	assert_false(_windows().is_open(OsApps.GOALS), "Le premier clic ne fait que sélectionner.")
	icon.button_pressed = true
	icon._gui_input(click)
	assert_true(_windows().is_open(OsApps.GOALS), "Un clic sur l'icône déjà sélectionnée l'ouvre.")


func test_a_real_double_click_opens_the_icon() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.double_click = true
	_overlay().icons().icon_of(OsApps.FOLIES)._gui_input(click)
	assert_true(_windows().is_open(OsApps.FOLIES))


func test_opening_an_app_twice_keeps_a_single_window() -> void:
	var first: OsWindow = _overlay().open_app(OsApps.CLIENT_HUB)
	_overlay().open_app(OsApps.BANK)
	var again: OsWindow = _overlay().open_app(OsApps.CLIENT_HUB)
	assert_same(again, first)
	assert_eq(_windows().open_apps(), [OsApps.CLIENT_HUB, OsApps.BANK] as Array[StringName])
	assert_eq(_windows().active_app(), OsApps.CLIENT_HUB, "La fenêtre rouverte passe au premier plan.")


func test_focus_brings_a_window_to_front() -> void:
	var hub: OsWindow = _overlay().open_app(OsApps.CLIENT_HUB)
	var bank: OsWindow = _overlay().open_app(OsApps.BANK)
	assert_true(bank.is_active())
	_windows().focus(hub)
	assert_eq(_windows().get_child(_windows().get_child_count() - 1), hub)
	assert_true(hub.is_active())
	assert_false(bank.is_active())


func test_taskbar_minimizes_then_restores_the_active_window() -> void:
	var gpu: OsWindow = _overlay().open_app(OsApps.GPU_MANAGER)
	_overlay().taskbar().button_of(OsApps.GPU_MANAGER).pressed.emit()
	assert_false(gpu.visible, "Un clic sur l'application active la réduit.")
	assert_true(_windows().is_minimized(OsApps.GPU_MANAGER))
	assert_eq(_windows().active_app(), &"")
	_overlay().taskbar().button_of(OsApps.GPU_MANAGER).pressed.emit()
	assert_true(gpu.visible)
	assert_true(gpu.is_active())


func test_close_button_removes_the_window_and_its_task() -> void:
	var bank: OsWindow = _overlay().open_app(OsApps.BANK)
	(bank.find_child("Fermer", true, false) as Button).pressed.emit()
	assert_false(_windows().is_open(OsApps.BANK))
	assert_null(_overlay().taskbar().button_of(OsApps.BANK))


func test_dragging_keeps_the_title_bar_on_screen() -> void:
	var bank: OsWindow = _overlay().open_app(OsApps.BANK)
	bank.move_by(Vector2(-10000, -10000))
	assert_eq(bank.position.y, 0.0)
	assert_eq(bank.position.x, OsWindow.KEEP_VISIBLE - bank.size.x)
	bank.move_by(Vector2(20000, 20000))
	var area: Vector2 = _windows().size
	assert_eq(bank.position.x, area.x - OsWindow.KEEP_VISIBLE)
	assert_eq(bank.position.y, area.y - WindowTitleBar.HEIGHT)


func test_start_menu_opens_apps_and_stands_up() -> void:
	var menu: StartMenu = _overlay().start_menu()
	_overlay().taskbar().start_button.pressed.emit()
	assert_true(menu.visible)
	(menu.find_child("Start_%s" % OsApps.GPU_MANAGER, true, false) as Button).pressed.emit()
	assert_false(menu.visible, "Le menu se ferme après un choix.")
	assert_true(_windows().is_open(OsApps.GPU_MANAGER))
	_overlay().taskbar().start_button.pressed.emit()
	(menu.find_child("StandUp", true, false) as Button).pressed.emit()
	await wait_until(func() -> bool: return _player().is_walking(), 3.0)
	assert_true(_player().is_walking())
	assert_false(_overlay().visible)


func test_app_messages_appear_as_notifications() -> void:
	_overlay().open_app(OsApps.GPU_MANAGER)
	var deploy: Button = null
	for node: Node in _overlay().find_children("*", "Button", true, false):
		if (node as Button).text == "Déployer":
			deploy = node as Button
	deploy.pressed.emit()
	assert_string_contains(_overlay().notifier().text(), "chargé sur")


func test_tray_shows_cash_and_offers_badge() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	assert_eq(_overlay().taskbar().tray.cash_text(), Money.format(session.company.ledger.balance_cents()))
	assert_eq(_overlay().icons().icon_of(OsApps.CLIENT_HUB).badge_count_text(), str(session.company.offers().size()))


## Espace doit rester la pause du temps : aucun contrôle du bureau ne prend le
## focus clavier.
func test_no_desktop_control_takes_keyboard_focus() -> void:
	for app: OsApp in OsApps.all():
		_overlay().open_app(app.id)
	_overlay().taskbar().start_button.pressed.emit()
	for node: Node in _overlay().find_children("*", "BaseButton", true, false):
		assert_eq((node as BaseButton).focus_mode, Control.FOCUS_NONE, "%s prend le focus." % node.get_path())


func test_cloud_shop_rents_a_server_and_the_machine_shows_up() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var window: OsWindow = _overlay().open_app(OsApps.CLOUD_SHOP)
	var rent: Button = window.find_child("Rent_alibubba_discovery", true, false) as Button
	assert_not_null(rent, "Le bouton de location existe.")
	rent.pressed.emit()
	assert_eq(session.company.rentals().size(), 1)
	assert_false(_overlay().notifier().text().is_empty())
	await wait_process_frames(2)
	assert_not_null(window.find_child("Provider_alibubba_cloud", true, false))


func test_bank_offers_loans() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var window: OsWindow = _overlay().open_app(OsApps.BANK)
	var borrow: Button = window.find_child("Borrow_small", true, false) as Button
	assert_not_null(borrow)
	var balance: int = session.company.ledger.balance_cents()
	borrow.pressed.emit()
	assert_gt(session.company.ledger.balance_cents(), balance)


func test_leaderboard_shows_rivals_and_switches_bench() -> void:
	var window: OsWindow = _overlay().open_app(OsApps.LEADERBOARD)
	assert_not_null(window.find_child("Ranking", true, false))
	assert_not_null(window.find_child("Rival_closedmind", true, false))
	var page: LeaderboardPage = window.find_child("*", true, false) as LeaderboardPage
	if page == null:
		for node: Node in window.find_children("*", "VBoxContainer", true, false):
			if node is LeaderboardPage:
				page = node as LeaderboardPage
	assert_not_null(page)
	page.show_bench(&"humanevil")
	await wait_process_frames(2)
	assert_eq(page.current_entries().size(), (_main.get_node("GameSession") as GameSession).data.competitors.size(), "Personne ne sert de modèle en début de partie.")


func test_locked_servers_wait_for_their_tier() -> void:
	var window: OsWindow = _overlay().open_app(OsApps.CLOUD_SHOP)
	var locked: Button = window.find_child("Rent_nimbus_h110x4", true, false) as Button
	assert_not_null(locked)
	assert_true(locked.disabled)
	assert_false((window.find_child("Rent_nimbus_7900", true, false) as Button).disabled)
	var bank: OsWindow = _overlay().open_app(OsApps.BANK)
	assert_not_null(bank.find_child("Tier", true, false))


func test_mail_app_opens_a_mail_and_signs_an_offer() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var offer: MailMessage = null
	for mail: MailMessage in session.company.mailbox.messages():
		if mail.is_offer():
			offer = mail
			break
	assert_not_null(offer, "Le premier jour amène des offres par mail.")
	var window: OsWindow = _overlay().open_app(OsApps.MAIL)
	var item: Button = window.find_child("Mail_%d" % offer.id, true, false) as Button
	assert_not_null(item)
	item.pressed.emit()
	await wait_process_frames(3)
	assert_true(offer.read)
	assert_eq(_overlay().icons().icon_of(OsApps.MAIL).badge_count_text(), str(session.company.mailbox.unread_count()))
	var accept: Button = window.find_child("AcceptFromMail", true, false) as Button
	assert_not_null(accept)
	accept.pressed.emit()
	assert_true(session.company.find_contract(offer.contract_id).is_active())


func test_saves_app_saves_then_loads_the_game() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	session.slots = SaveSlots.new("user://test_saves_ui")
	var window: OsWindow = _overlay().open_app(OsApps.SAVES)
	(window.find_child("Save_3", true, false) as Button).pressed.emit()
	assert_true(session.slots.exists(3))
	assert_eq(session.active_slot, 3)
	var cash: int = session.company.ledger.balance_cents()
	session.company.ledger.debit(1_000, &"test", "Dépense oubliée", 0)
	await wait_process_frames(2)
	(window.find_child("Load_3", true, false) as Button).pressed.emit()
	assert_eq(session.company.ledger.balance_cents(), cash)
	session.delete_save(3)
	assert_false(session.slots.exists(3))


func test_goals_app_shows_the_current_goal_and_the_campaign() -> void:
	var window: OsWindow = _overlay().open_app(OsApps.GOALS)
	var current: Node = window.find_child("Current", true, false)
	assert_not_null(current)
	assert_not_null(window.find_child("Goal_first_contract", true, false))
	assert_not_null(window.find_child("Progress", true, false))


func test_lab_starts_then_cancels_a_training_run() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var window: OsWindow = _overlay().open_app(OsApps.LAB)
	var start: Button = window.find_child("StartButton", true, false) as Button
	assert_not_null(start, "Le bouton de lancement existe.")
	assert_false(start.disabled, "Le projet par défaut est abordable dès le début.")
	start.pressed.emit()
	assert_true(session.company.lab.is_busy())
	await wait_process_frames(2)
	var cancel: Button = window.find_child("CancelButton", true, false) as Button
	assert_not_null(cancel, "L'entraînement en cours s'affiche.")
	cancel.pressed.emit()
	assert_false(session.company.lab.is_busy())


func test_monte_tout_sends_a_kit_to_the_workbench() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	session.company.ledger.credit(1_000_000, &"test", "test", 0)
	var matos: OsWindow = _overlay().open_app(OsApps.MATOS)
	var link: Button = matos.find_child("OpenMonteTout", true, false) as Button
	assert_not_null(link, "Matos renvoie vers Monte-Tout.")
	link.pressed.emit()
	await wait_process_frames(2)
	var window: OsWindow = _overlay().open_app(OsApps.MONTE_TOUT)
	(window.find_child("Open_psu", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	(window.find_child("Pick_psu_1200", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	var order: Button = window.find_child("Order", true, false) as Button
	assert_false(order.disabled, "Le kit conseillé est compatible.")
	order.pressed.emit()
	assert_eq(session.company.workshop.orders.size(), 1)
	assert_eq(session.company.workshop.active().picks[&"psu"], &"psu_1200", "Le choix du joueur est respecté.")
	assert_eq(session.company.bought_servers().size(), 0, "Rien ne tourne avant le montage.")
	await wait_process_frames(2)
	assert_not_null(window.find_child("Order_%d" % session.company.workshop.active().id, true, false))
	assert_true((window.find_child("Delegate", true, false) as Button).disabled, "Le stagiaire attend un exemple.")


func test_linkedout_hires_a_candidate() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var window: OsWindow = _overlay().open_app(OsApps.LINKEDOUT)
	var candidate: Employee = session.company.staff.candidates[0]
	session.company.tier.index = 4
	window.refresh()
	var hire: Button = window.find_child("Hire_%d" % candidate.id, true, false) as Button
	assert_not_null(hire, "Les candidats de la semaine sont proposés.")
	hire.pressed.emit()
	assert_eq(session.company.staff.size(), 1)
	await wait_process_frames(2)
	assert_not_null(window.find_child("Employee_%d" % candidate.id, true, false))


func test_mail_offers_saga_choices_and_shows_the_answer() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var mail: MailMessage = session.company.saga.tick(session.data.saga, 50)
	session.company.mailbox.add(mail)
	var window: OsWindow = _overlay().open_app(OsApps.MAIL)
	(window.page as MailPage).open_mail(mail.id)
	window.refresh()
	var choice: Button = window.find_child("Choice_%s" % mail.choices[0].id, true, false) as Button
	assert_not_null(choice, "Le mail de Jean-Michel propose des réponses.")
	choice.pressed.emit()
	assert_false(mail.answer.is_empty())
	await wait_process_frames(2)
	assert_not_null(window.find_child("Answer", true, false))


func test_pitchr_pitches_an_investor() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var window: OsWindow = _overlay().open_app(OsApps.PITCHR)
	var investor: Investor = session.data.funding.investors_for(session.data.funding.rounds[0].id)[0]
	var pitch: Button = window.find_child("Pitch_%s" % investor.id, true, false) as Button
	assert_not_null(pitch, "Pitchr propose les investisseurs de la première levée.")
	pitch.pressed.emit()
	assert_gt(session.company.funding.cooldown_until_day, 0, "Le pitch a eu lieu, réussi ou raté.")
	await wait_process_frames(2)
	assert_not_null(window.find_child("Blocked", true, false), "Après un pitch, il faut attendre.")


func test_windows_open_full_screen_on_phone() -> void:
	_windows().always_maximize = true
	var window: OsWindow = _overlay().open_app(OsApps.LEADERBOARD)
	assert_true(window.maximized, "Sur téléphone, chaque appli prend tout l'écran.")
	assert_eq(window.size, _windows().size)
	assert_not_null(window.find_child("Tiles", true, false), "La bannière de l'appli montre ses chiffres.")


func test_overfit_cloud_launches_the_api_and_sets_its_price() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	session.deploy(Company.HOME_DEPLOYMENT, &"lama_3_1_8b", &"q4")
	var window: OsWindow = _overlay().open_app(OsApps.OVERFIT_CLOUD)
	var launch: Button = window.find_child("Api_Launch", true, false) as Button
	assert_not_null(launch, "L'API peut être mise en ligne.")
	launch.pressed.emit()
	assert_true(session.company.products.api.online)
	var price: int = session.company.products.api.price_cents
	(window.find_child("ApiPrice_Up", true, false) as Button).pressed.emit()
	assert_gt(session.company.products.api.price_cents, price)
	await wait_process_frames(2)
	var stop: Button = window.find_child("Api_Stop", true, false) as Button
	assert_true(stop.visible, "Une fois en ligne, l'API peut être coupée.")
	assert_not_null(window.find_child("Locked", true, false), "Le chatbot attend le palier Startup.")


func test_pioupiou_publishes_a_post_of_the_player() -> void:
	var session: GameSession = _main.get_node("GameSession") as GameSession
	var window: OsWindow = _overlay().open_app(OsApps.PIOUPIOU)
	assert_not_null(window.find_child("Post_0", true, false), "Le fil a déjà des posts au jour 1.")
	var publish: Button = window.find_child("Publish_meme", true, false) as Button
	assert_not_null(publish)
	assert_true((window.find_child("Publish_apology", true, false) as Button).disabled, "Pas d'excuses sans panne.")
	publish.pressed.emit()
	assert_eq(session.company.feed.last_player_day, session.time.clock.day())
	await wait_process_frames(2)
	assert_true((window.find_child("Publish_big_claim", true, false) as Button).disabled, "Un seul post par jour.")
