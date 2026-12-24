class_name PrologueDirector
extends Node
## Mène le prologue d'une nouvelle partie : l'introduction façon cinéma, puis
## une étape à la fois (data/prologue.json), avec la carte en haut de l'écran,
## la flèche au-dessus du bon objet et l'icône à ouvrir sur le PC. Le temps
## reste en pause jusqu'à l'étape qui le relance. Chaque étape se termine sur
## un événement de la partie, vu une fois (regarder le tableau, ouvrir Mail) ou
## constaté à chaque image (un modèle qui tourne, un client signé), ce qui
## permet de faire les choses dans le désordre. L'avancée est dans la
## sauvegarde (`Company.prologue`).

const EVENTS: Array[StringName] = [&"looked_at_board", &"sat_at_computer", &"opened_mail", &"model_running",
		&"contract_signed", &"stood_up", &"entered_street", &"day_closed"]
const TARGETS: Array[StringName] = [&"board", &"computer", &"door", &"bed", &"none"]
## Le tableau : centre de l'ardoise et haut du chevalet, repère du garage.
const BOARD_CENTER: Vector3 = Vector3(-0.836, 0.88, -2.92)
const BOARD_MARKER: Vector3 = Vector3(-0.836, 1.72, -2.98)
## Regarder le tableau : assez près, assez en face, assez longtemps.
const LOOK_DISTANCE: float = 4.6
const LOOK_DOT: float = 0.9
const LOOK_SECONDS: float = 0.6
const MARKER_LIFT: Dictionary[StringName, float] = {&"computer": 0.72, &"door": 1.25, &"bed": 0.75}
## Une étape reste à l'écran au moins ce temps, même déjà faite : on la lit.
const MIN_STEP_SECONDS: float = 1.6

var _session: GameSession
var _time: GameTime
var _player: FirstPersonPlayer
var _hud: GameHud
var _computer: ComputerOverlay
var _world: WorldController
var _garage: Node3D
var _sounds: FeedbackSounds
var _intro: PrologueIntro = PrologueIntro.new()
var _card: PrologueCard = PrologueCard.new()
var _marker: PrologueMarker = PrologueMarker.new()
var _running: bool = false
var _seen: Dictionary[StringName, bool] = {}
var _look_time: float = 0.0
var _hinted_app: StringName = &""
var _step_time: float = 0.0
## Les tests passent les étapes sans attendre.
var min_step_seconds: float = MIN_STEP_SECONDS


func _init() -> void:
	name = "PrologueDirector"
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(session: GameSession, time: GameTime, player: FirstPersonPlayer, hud: GameHud,
		computer: ComputerOverlay, world: WorldController, garage: Node3D, sounds: FeedbackSounds) -> void:
	_session = session
	_time = time
	_player = player
	_hud = hud
	_computer = computer
	_world = world
	_garage = garage
	_sounds = sounds
	add_child(_intro)
	add_child(_card)
	add_child(_marker)
	_intro.chosen.connect(_on_intro_chosen)
	_card.skip_requested.connect(skip)
	_card.outro_closed.connect(_on_outro_closed)
	_computer.windows().window_opened.connect(func(app_id: StringName) -> void:
		if app_id == OsApps.MAIL:
			_see(&"opened_mail"))
	_session.day_closed.connect(func(_report: DayReport) -> void: _see(&"day_closed"))
	_session.loaded.connect(_on_session_loaded)


## Lance (ou reprend) le prologue si la partie en a un en cours.
func begin() -> void:
	if _running or _intro.visible or not _has_prologue():
		return
	_seen.clear()
	if _company().prologue.step == 0:
		_time.set_speed(TimeScale.Speed.PAUSED)
		_player.set_locked(true)
		_hud.set_crosshair_visible(false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_intro.play(_session.data.prologue.intro)
		return
	_start()


func skip() -> void:
	if not _has_prologue():
		return
	_company().prologue.skip()
	_stop()
	_card.visible = false
	if _time.speed() == TimeScale.Speed.PAUSED:
		_time.set_speed(TimeScale.Speed.X1)
	_hud.show_toast("Prologue passé : votre objectif est %s, les niveaux dans l'appli Objectifs." %
			("à votre poignet gauche" if VrMode.active else "en haut à gauche"))
	_session.changed.emit()


func is_running() -> bool:
	return _running


## L'introduction est à l'écran : le reste du jeu attend.
func is_blocking() -> bool:
	return _intro.visible


func intro() -> PrologueIntro:
	return _intro


func card() -> PrologueCard:
	return _card


func marker() -> PrologueMarker:
	return _marker


func current_step() -> PrologueStep:
	return _session.data.prologue.at(_company().prologue.step) if _has_prologue() else null


## Signale un événement de la partie (le joueur s'est assis, a ouvert Mail…).
func notify(event: StringName) -> void:
	_see(event)


func _process(delta: float) -> void:
	if not _running:
		return
	var step: PrologueStep = current_step()
	if step == null:
		return
	_watch_board(delta)
	_step_time += delta
	if _step_time >= min_step_seconds and _is_done(step.done):
		_complete()
		return
	_card.set_docked(_computer.visible)
	_place_marker(step)
	_hint(step.app_target() if _computer.visible else &"")


func _start() -> void:
	_running = true
	_hud.set_goal_hidden(true)
	var step: PrologueStep = current_step()
	if step == null:
		return
	if _time_still_paused():
		_time.set_speed(TimeScale.Speed.PAUSED)
	_show(step)


func _on_intro_chosen(play: bool) -> void:
	_player.set_locked(false)
	_hud.set_crosshair_visible(true)
	if not TouchInput.is_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if play:
		_start()
	else:
		skip()


func _complete() -> void:
	var step: PrologueStep = current_step()
	var catalog: PrologueCatalog = _session.data.prologue
	_sounds.play(&"goal")
	var finished: bool = _company().prologue.advance(catalog.size())
	if step.resume_time and _time.speed() == TimeScale.Speed.PAUSED:
		_time.set_speed(TimeScale.Speed.X1)
	_session.changed.emit()
	if finished:
		_stop()
		_card.show_outro(catalog.outro_title, catalog.outro_hand_text if VrMode.active else catalog.outro_text)
		if _computer.visible or TouchInput.is_enabled():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	_show(current_step())


func _show(step: PrologueStep) -> void:
	_step_time = 0.0
	_card.show_step(_company().prologue.step, _session.data.prologue.size(), step, TouchInput.is_enabled())
	_card.set_docked(_computer.visible)
	_place_marker(step)


func _stop() -> void:
	_running = false
	_hud.set_goal_hidden(false)
	_marker.hide_marker()
	_hint(&"")


func _on_outro_closed() -> void:
	if not _computer.visible and not TouchInput.is_enabled():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_session_loaded() -> void:
	_stop()
	_card.visible = false


## Vu une fois pendant le prologue, ou vrai à cet instant.
func _is_done(event: StringName) -> bool:
	if _seen.has(event):
		return true
	var company: Company = _company()
	match event:
		&"sat_at_computer":
			return _computer.visible
		&"stood_up":
			return not _computer.visible
		&"model_running":
			for deployment: Deployment in company.deployments():
				if deployment.is_serving():
					return true
			return false
		&"contract_signed":
			return company.stats.contracts_signed > 0
		&"entered_street":
			return _world != null and _world.zone() == WorldZones.STREET
	return false


func _see(event: StringName) -> void:
	if _running:
		_seen[event] = true


func _watch_board(delta: float) -> void:
	if _seen.has(&"looked_at_board") or _computer.visible:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _garage == null or not _garage.is_visible_in_tree():
		return
	var to_board: Vector3 = _garage.to_global(BOARD_CENTER) - camera.global_position
	var facing: float = (-camera.global_basis.z).dot(to_board.normalized())
	if to_board.length() <= LOOK_DISTANCE and facing >= LOOK_DOT:
		_look_time += delta
		if _look_time >= LOOK_SECONDS:
			_see(&"looked_at_board")
	else:
		_look_time = 0.0


func _place_marker(step: PrologueStep) -> void:
	var point: Variant = _marker_point(step.target)
	if point == null or _computer.visible:
		_marker.hide_marker()
		return
	_marker.point_at(point as Vector3)


func _marker_point(target: StringName) -> Variant:
	if _garage == null:
		return null
	var in_street: bool = _world != null and _world.zone() == WorldZones.STREET
	match target:
		&"board":
			return _garage.to_global(BOARD_MARKER) if not in_street else null
		&"computer", &"door", &"bed":
			if in_street:
				var door: Node3D = _world.zones.street().get_node_or_null("Buildings/Building_garage/Door") as Node3D
				return door.global_position + Vector3(0.0, 1.4, 0.0) if door != null and target == &"bed" else null
			var names: Dictionary[StringName, String] = {&"computer": "Computer", &"door": "FrontDoor", &"bed": "Bed"}
			var node: Node3D = _garage.get_node_or_null("Interactables/" + names[target]) as Node3D
			return node.global_position + Vector3(0.0, MARKER_LIFT[target], 0.0) if node != null else null
	return null


func _hint(app_id: StringName) -> void:
	if app_id == _hinted_app:
		return
	_hinted_app = app_id
	_computer.hint_app(app_id)


## Avant l'étape qui relance le temps, la journée attend le joueur.
func _time_still_paused() -> bool:
	var steps: Array[PrologueStep] = _session.data.prologue.steps
	for i: int in range(_company().prologue.step, steps.size()):
		if steps[i].resume_time:
			return true
	return false


func _has_prologue() -> bool:
	return _session != null and _session.is_ready() and _session.data.prologue != null \
			and _company().prologue.is_active() and not _company().sandbox


func _company() -> Company:
	return _session.company
