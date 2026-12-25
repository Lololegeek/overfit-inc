extends Node3D
## Scène de jeu : relie le joueur, l'horloge, le HUD, l'écran du PC, le menu
## pause, les interactions du garage (dormir, s'asseoir au bureau...) et le
## monde dehors (la rue, les lieux, les boutiques, la voiture).

const WAKE_UP_HOUR: int = 7
const SPEED_KEYS: Dictionary[StringName, TimeScale.Speed] = {
	InputActions.TIME_SPEED_1: TimeScale.Speed.X1,
	InputActions.TIME_SPEED_2: TimeScale.Speed.X2,
	InputActions.TIME_SPEED_3: TimeScale.Speed.X3,
}

## Faux dans les tests : la partie démarre directement, sans écran titre.
@export var show_title: bool = true

## Après « Nouvelle partie » sur un écran de fin, on saute l'écran titre une fois.
static var _skip_title_once: bool = false

@onready var _time: GameTime = $GameTime
@onready var _session: GameSession = $GameSession
@onready var _player: FirstPersonPlayer = $Player
@onready var _hud: GameHud = $GameHud
@onready var _computer: ComputerOverlay = $ComputerOverlay
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _sun: DaylightCycle = $Garage/Lights/WindowSun
@onready var _environment: WorldEnvironment = $WorldEnvironment
@onready var _garage: GarageRoom = $Garage

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _graphics: GraphicsController = GraphicsController.new()
var _touch: TouchControls = null
var _sleeping: bool = false
var _game_over: GameOverOverlay = GameOverOverlay.new()
var _victory: VictoryOverlay = VictoryOverlay.new()
var _title: TitleScreen = TitleScreen.new()
var _world: WorldController = WorldController.new()
var _world_ready: bool = false
var _arrivals: LevelArrivals = null
var _level_card: LevelUpCard = LevelUpCard.new()
var _sounds: FeedbackSounds = FeedbackSounds.new()
var _prologue: PrologueDirector = PrologueDirector.new()


func _ready() -> void:
	InputActions.register()
	_rng.randomize()
	_show_build_info()
	_setup_world()
	_setup_graphics()
	_setup_touch_controls()
	_time.advanced.connect(_on_time_advanced)
	_time.speed_changed.connect(_hud.set_speed)
	_time.speed_changed.connect(_computer.set_speed)
	_player.focus_changed.connect(_hud.set_prompt)
	_pause_menu.resume_requested.connect(_close_pause_menu)
	_pause_menu.skip_prologue_requested.connect(func() -> void:
		_close_pause_menu()
		_prologue.skip())
	EventBus.interaction_requested.connect(_on_interaction_requested)
	_session.day_closed.connect(_on_day_closed)
	_session.bankrupted.connect(_on_bankrupted)
	add_child(_game_over)
	_game_over.restart_requested.connect(_restart)
	add_child(_victory)
	_victory.restart_requested.connect(_restart)
	_victory.continue_requested.connect(_resume_play)
	add_child(_title)
	_title.new_game_requested.connect(_start_new_game)
	_title.sandbox_requested.connect(_start_sandbox)
	_title.load_requested.connect(_load_from_title)
	_session.goal_completed.connect(_on_goal_completed)
	_session.achievement_unlocked.connect(_on_achievement_unlocked)
	_session.won.connect(_on_won)
	_session.sold.connect(_on_sold)
	_session.changed.connect(_update_cash)
	_computer.bind(_session)
	add_child(_level_card)
	_arrivals = LevelArrivals.connect_to(_session, _hud, _computer, _level_card)
	_setup_feedback_sounds()
	add_child(_prologue)
	_prologue.setup(_session, _time, _player, _hud, _computer, _world, _garage, _sounds)
	_computer.stand_up_requested.connect(_stand_up)
	_update_cash()
	_on_time_advanced(_time.clock)
	_hud.set_speed(_time.speed())
	_computer.set_speed(_time.speed())
	_capture_mouse()
	var boot_choice: StringName = BootHandoff.take_choice()
	if boot_choice != BootHandoff.NONE:
		_start_from_boot.call_deferred(boot_choice, BootHandoff.slot())
	elif show_title and not _skip_title_once and _session.is_ready():
		_open_title()
	elif _skip_title_once:
		_prologue.begin.call_deferred()
	_skip_title_once = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and (_player.is_walking() or _player.is_driving()) and not _pause_menu.is_open() \
			and not _is_blocked_by_overlay():
		_open_pause_menu()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked_by_overlay():
		return
	if event.is_action_pressed(InputActions.PAUSE_MENU):
		get_viewport().set_input_as_handled()
		if _player.state() == FirstPersonPlayer.State.SEATED:
			_stand_up()
		elif not _sleeping:
			_open_pause_menu()
		return
	if event.is_action_pressed(InputActions.INTERACT) and _player.state() == FirstPersonPlayer.State.SEATED:
		get_viewport().set_input_as_handled()
		_stand_up()
		return
	if event.is_action_pressed(InputActions.TIME_TOGGLE_PAUSE):
		_time.toggle_pause()
		return
	for action: StringName in SPEED_KEYS:
		if event.is_action_pressed(action):
			_time.set_speed(SPEED_KEYS[action])
			return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and (_player.is_walking() or _player.is_driving()):
		_capture_mouse()


func _show_build_info() -> void:
	var data: GameData = _session.data
	if data.is_valid():
		_hud.set_build_info(BuildInfo.display_label(), "Données : %s" % data.summary(), true)
		return
	for error: String in data.errors():
		push_error(error)
	_hud.set_build_info(BuildInfo.display_label(),
			"Données invalides : %d erreur(s), voir la console." % data.errors().size(), false)


func _setup_world() -> void:
	var world_data: WorldData = WorldData.load_all()
	for error: String in world_data.errors():
		push_error(error)
	_world.name = "World"
	add_child(_world)
	_world.setup(world_data, _session, _player, _hud, _garage, _environment.environment)
	_world.menu_closed.connect(_capture_mouse)
	_world_ready = world_data.is_valid() and _session.is_ready()


func _setup_graphics() -> void:
	_graphics.name = "Graphics"
	add_child(_graphics)
	_graphics.setup(self, _environment.environment)
	_world.zones.built.connect(_graphics.apply_to)
	_pause_menu.set_graphics(_graphics.current())
	_pause_menu.graphics_changed.connect(_graphics.change)
	_graphics.changed.connect(_pause_menu.set_graphics)


func _setup_touch_controls() -> void:
	if not TouchInput.is_enabled() or VrMode.active:
		return
	_touch = TouchControls.new()
	add_child(_touch)
	_touch.bind(_player)
	_touch.looked.connect(_player.look)
	_touch.looked.connect(_world.look_from_car)
	_touch.speed_cycle_requested.connect(_cycle_speed)


## Bouton tactile de vitesse : x1, x2, x3, puis retour à x1 (et reprise si le
## temps était en pause).
func _cycle_speed() -> void:
	match _time.speed():
		TimeScale.Speed.X1:
			_time.set_speed(TimeScale.Speed.X2)
		TimeScale.Speed.X2:
			_time.set_speed(TimeScale.Speed.X3)
		_:
			_time.set_speed(TimeScale.Speed.X1)


func _on_time_advanced(clock: GameClock) -> void:
	_hud.set_clock(clock)
	_sun.apply_clock(clock)
	_garage.apply_clock(clock)
	_world.apply_clock(clock)
	if _computer.visible:
		_computer.set_clock(clock)


func _on_day_closed(report: DayReport) -> void:
	var headline: String = "Bilan du jour %d : %s" % [report.day + 1, report.headline()]
	_hud.show_toast(headline)
	if _computer.visible:
		_computer.notify(headline)


func _on_bankrupted(report: DayReport) -> void:
	_time.set_speed(TimeScale.Speed.PAUSED)
	if _player.state() == FirstPersonPlayer.State.SEATED:
		_stand_up()
	_world.stop_driving()
	_player.set_locked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_game_over.show_report(report, _session.company)


func _restart() -> void:
	_skip_title_once = true
	get_tree().paused = false
	SceneHost.restart(self)


func _is_blocked_by_overlay() -> bool:
	return _game_over.visible or _victory.visible or _title.visible or _prologue.is_blocking()


func _open_title() -> void:
	_time.set_speed(TimeScale.Speed.PAUSED)
	_player.set_locked(true)
	_hud.set_crosshair_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_title.open(_session.slots, _session.data, _rng.randi())


## Reprend le jeu après l'écran titre ou l'écran de victoire.
func _resume_play() -> void:
	_time.set_speed(TimeScale.Speed.X1)
	_player.set_locked(false)
	_hud.set_crosshair_visible(true)
	_capture_mouse()


## Nouvelle partie : le jeu reprend et le prologue s'ouvre sur l'histoire.
func _start_new_game() -> void:
	_resume_play()
	_prologue.begin()


## Applique le choix fait sur l'écran titre de la scène de démarrage.
func _start_from_boot(choice: StringName, slot: int) -> void:
	if not _session.is_ready():
		_resume_play()
		return
	match choice:
		BootHandoff.SANDBOX:
			_start_sandbox()
		BootHandoff.LOAD:
			_load_from_title(slot)
		_:
			_start_new_game()


func _start_sandbox() -> void:
	_session.start_sandbox()
	_hud.show_toast("Mode Sandbox : un milliard d'euros, aucun objectif, aucune limite. Amusez-vous.")
	_resume_play()


func _load_from_title(slot: int) -> void:
	var error: String = _session.load_game(slot)
	_hud.show_toast(error if not error.is_empty() else "Partie chargée : on reprend là où vous en étiez.")
	_resume_play()
	_prologue.begin()


func _on_goal_completed(goal: GoalDef) -> void:
	var line: String = "Objectif atteint : %s (%s)" % [goal.title, goal.reward_text()]
	_hud.show_toast(line)
	if _computer.visible:
		_computer.notify(line)


func _on_achievement_unlocked(achievement: AchievementDef) -> void:
	var line: String = "Trophée débloqué : %s" % achievement.name
	_hud.show_toast(line)
	if _computer.visible:
		_computer.notify(line)


func _on_won(_goal: GoalDef) -> void:
	_freeze_for_ending()
	_victory.show_victory(_session.company, _time.clock.day())


## Fin alternative : Overfit Inc. a été vendue à un géant.
func _on_sold() -> void:
	_freeze_for_ending()
	_victory.show_exit(_session.company, _session.data.acquisitions, _time.clock.day())


func _freeze_for_ending() -> void:
	_time.set_speed(TimeScale.Speed.PAUSED)
	if _player.state() == FirstPersonPlayer.State.SEATED:
		_stand_up()
	_world.stop_driving()
	_player.set_locked(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_cash() -> void:
	if _session.is_ready():
		_hud.set_cash(_session.company.ledger.balance_cents(), _session.company.sandbox)
		_hud.set_company(_session.company)


func _on_interaction_requested(action: StringName, source: Node3D) -> void:
	var refusal: String = LevelGate.refusal(action, _session.company if _session.is_ready() else null)
	if not refusal.is_empty():
		_hud.show_toast(refusal)
		return
	if _world_ready and _world.handle_interaction(action, source):
		return
	match action:
		&"sleep":
			_sleep()
		&"use_computer":
			_sit_at_computer(source as Interactable)
		AppShortcut.ACTION:
			_open_app_from_garage(AppShortcut.app_of(source))
		_:
			var line: String = InteractionMessages.pick(action, _rng)
			if not line.is_empty():
				_hud.show_toast(line)


func _sleep() -> void:
	if _sleeping:
		return
	_sleeping = true
	_player.set_locked(true)
	_hud.set_crosshair_visible(false)
	await _hud.fade(true).finished
	var slept: int = _time.skip_to(WAKE_UP_HOUR)
	@warning_ignore("integer_division")
	_hud.show_toast("Vous avez dormi %d h %02d." % [slept / GameClock.TICKS_PER_HOUR, slept % GameClock.TICKS_PER_HOUR])
	await _hud.fade(false).finished
	_player.set_locked(false)
	_hud.set_crosshair_visible(true)
	_sleeping = false


func _sit_at_computer(source: Interactable) -> void:
	if source == null or source.view_anchor == null:
		push_error("Le bureau n'a pas de point de vue assis.")
		return
	_player.sit_at(source.view_anchor)
	_hud.set_crosshair_visible(false)
	_computer.open(_time.clock)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Raccourci du garage (vitrine, écran de bord, télé) : au bureau, appli ouverte.
func _open_app_from_garage(app_id: StringName) -> void:
	var computer: Interactable = get_node_or_null("Garage/Interactables/Computer") as Interactable
	if computer == null or app_id.is_empty():
		return
	if _session.is_ready() and not AppUnlocks.is_unlocked(app_id, _session.company):
		_hud.show_toast(LevelGate.refusal_for(app_id, _session.company))
		return
	_sit_at_computer(computer)
	_computer.open_app(app_id)


func _stand_up() -> void:
	_computer.close()
	_player.stand_up()
	_hud.set_crosshair_visible(true)
	_capture_mouse()


func _open_pause_menu() -> void:
	_player.set_locked(true)
	_world.set_paused(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause_menu.set_prologue_skippable(_prologue.is_running())
	_pause_menu.open()


func _close_pause_menu() -> void:
	_pause_menu.close()
	_player.set_locked(false)
	_world.set_paused(false)
	_capture_mouse()


## Sur écran tactile, la souris n'est jamais capturée : les doigts doivent
## rester libres pour les boutons et l'interface.
## Sons de l'interface et souffle des serveurs du garage.
func _setup_feedback_sounds() -> void:
	add_child(_sounds)
	_hud.toast_shown.connect(func(text: String) -> void: _sounds.play(FeedbackSounds.for_toast(text)))
	_computer.app_message.connect(func(text: String, is_error: bool) -> void:
		_sounds.play(FeedbackSounds.for_app_message(text, is_error)))
	_computer.windows().window_opened.connect(func(_app_id: StringName) -> void: _sounds.play(&"ui_open"))
	_computer.taskbar().start_pressed.connect(func() -> void: _sounds.play(&"ui_click"))
	EventBus.interaction_requested.connect(func(_action: StringName, _source: Node3D) -> void: _sounds.play(&"ui_click"))
	_computer.windows().window_closed.connect(func(_app_id: StringName) -> void: _sounds.play(&"ui_close"))
	_world.bench.sounded.connect(_sounds.play)
	_world.shop_panel.purchased.connect(func(_shop: StringName, _item: StringName, outcome: StreetOutcome) -> void:
		_sounds.play(&"error" if not outcome.error.is_empty() else &"cash"))
	var rack: Node3D = _garage.get_node_or_null("ServerRack") as Node3D
	if rack != null:
		var hum: LoopingSound = LoopingSound.create(&"hum_loop", true, -18.0, 7.0)
		hum.position = Vector3(0, 1.0, 0.3)
		rack.add_child(hum)


func _capture_mouse() -> void:
	if TouchInput.is_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_player.notify_mouse_captured()
