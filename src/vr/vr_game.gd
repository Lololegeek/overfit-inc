class_name VrGame
extends Node3D
## Le jeu dans le casque. Il tourne tel quel dans un écran virtuel (`VrDisplay`)
## dont il partage le monde 3D ; ce nœud lui ajoute un corps, des mains et des
## écrans flottants. Scène principale de la version Quest ; sur ordinateur, `boot`
## l'ouvre quand le jeu est lancé pour le casque (`VrLaunch`).

const FIRST_SCENE: String = "res://src/game/boot.tscn"
const DEFAULT_RATE: float = 72.0
## OpenXRInterface.PERF_SETTINGS_LEVEL_SUSTAINED_HIGH
const SUSTAINED_HIGH: int = 2
## Bords moins détaillés, pour la puce du Quest : modérément, sinon les textes de
## la scène bavent ; et pas du tout tant qu'on lit un écran.
const FOVEATION: int = 2
## Image un peu plus fine que celle proposée par le casque. Quand la rue est trop
## lourde, la définition dynamique du Quest la réduit d'elle-même.
const DEFINITION: float = 1.2

var rig: VrRig = null
var display: VrDisplay = VrDisplay.new()
var grabber: VrGrabber = VrGrabber.new()
var locomotion: VrLocomotion = VrLocomotion.new()
var pointers: VrPointers = VrPointers.new()
var bench: VrBench = VrBench.new()
var drive: VrDrive = VrDrive.new()
var social: VrSocial = VrSocial.new()
var lobby: VrLobby = null
var comfort: VrComfort = null
## Vide dans les tests : ils apportent leur propre scène.
@export var first_scene: String = FIRST_SCENE
## Fichier des réglages du casque ; les tests ont le leur.
@export var comfort_path: String = GraphicsSettingsStore.DEFAULT_PATH
var _player: FirstPersonPlayer = null
var _world: WorldController = null
var _time: GameTime = null
var _placed: bool = false
var _graphics: GraphicsController = null
var _headset: XRInterface = null
var _reading: bool = false
var _contact_shadows: Array[VrShadows] = []


func _ready() -> void:
	name = "VrGame"
	# Les mains restent vivantes quand le jeu est en pause.
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = 10
	InputActions.register()
	comfort = VrComfortStore.open(comfort_path)
	VrMode.start(get_viewport(), comfort, VrLaunch.is_requested() and GraphicsApplier.supports_screen_aa())
	rig = VrRig.create(_start_headset())
	add_child(rig)
	rig.process_physics_priority = 10
	display.setup(rig)
	add_child(display)
	display.canvas.process_mode = Node.PROCESS_MODE_PAUSABLE
	grabber.setup(rig)
	add_child(grabber)
	locomotion.setup(rig)
	add_child(locomotion)
	pointers.setup(rig, grabber, locomotion)
	add_child(pointers)
	bench.setup(rig, display.canvas)
	add_child(bench)
	drive.setup(rig, display.canvas)
	add_child(drive)
	social.setup(rig)
	add_child(social)
	comfort.changed.connect(func() -> void:
		VrComfortStore.save(comfort, comfort_path)
		_apply_comfort())
	_apply_comfort()
	display.watch.speed_chosen.connect(func(speed: TimeScale.Speed) -> void:
		if is_instance_valid(_time):
			_time.set_speed(speed))
	display.watch.menu_pressed.connect(open_menu)
	display.watch.posture_toggled.connect(_toggle_posture)
	display.watch.recenter_pressed.connect(recenter)
	for hand: VrHand in rig.hands:
		hand.controller.button_pressed.connect(_on_button)
	display.canvas.child_entered_tree.connect(func(scene: Node) -> void: _welcome.call_deferred(scene))
	if not first_scene.is_empty():
		display.canvas.add_child((load(first_scene) as PackedScene).instantiate())


func _exit_tree() -> void:
	VrMode.stop()


## Touche « menu » : pause, retour, ou on se lève du PC.
func open_menu() -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = InputActions.PAUSE_MENU
	event.pressed = true
	display.canvas.push_input(event)


func _apply_comfort() -> void:
	if rig.main_side != comfort.main_side():
		locomotion.stop()
		rig.main_side = comfort.main_side()
	rig.vignette.shield = comfort.shield
	locomotion.smooth = comfort.turning == VrComfort.Turning.SMOOTH
	locomotion.snap_degrees = comfort.snap_degrees()
	locomotion.travel.walking_hand = comfort.hand_walk


func recenter() -> void:
	if _player != null and not rig.is_seated():
		rig.recenter(_player.global_position, rig.yaw())
	display.bring_panel()


func _process(delta: float) -> void:
	_place_once()
	rig.advance(delta)
	_follow_state()
	var modal: bool = display.is_modal()
	var free: bool = _has_player() and _player.is_walking() and not modal and not get_tree().paused
	if not free:
		grabber.drop_all()
		locomotion.stop()
	bench.advance(free, delta)
	drive.advance(delta)
	pointers.screens = display.touchable()
	pointers.screens.append_array(bench.touchable())
	pointers.muted_action = AssemblyBench.ACTION if bench.is_working() else &""
	pointers.advance(free, delta)
	if not drive.is_driving():
		locomotion.advance(free, not pointers.is_over_screen(rig.main_hand()), delta)
	social.advance(free, drive.is_driving() and not modal and not get_tree().paused, delta)
	rig.vignette.in_car = drive.is_driving()
	rig.vignette.motion = 0.0 if get_tree().paused else drive.motion() if drive.is_driving() else locomotion.motion
	display.notes_height = VrDisplay.NOTES_HIGH if bench.is_working() else VrDisplay.NOTES_LOW
	display.advance(delta)
	_sharpen(display.is_reading() or bench.is_working())
	if is_instance_valid(_time):
		display.watch.set_clock(_time.clock)
		display.watch.status.set_speed(_time.speed())


## Assis au PC, au volant ou debout : le corps du joueur suit l'état du jeu.
func _follow_state() -> void:
	if not _has_player():
		return
	if _player.is_driving() and not drive.is_driving():
		drive.enter(_world.car())
	elif not _player.is_driving() and drive.is_driving():
		drive.leave()
	var anchor: Node3D = _player.seat_anchor()
	if anchor != null and not rig.is_seated():
		rig.blackout.blink()
		rig.sit(anchor, true)
		display.bring_panel()
	elif anchor == null and rig.is_seated() and not drive.is_driving():
		rig.blackout.blink()
		rig.get_up()


## Une scène du jeu vient d'entrer dans l'écran virtuel.
func _welcome(scene: Node) -> void:
	if not is_instance_valid(scene) or not scene.is_inside_tree():
		return
	display.scan(scene)
	_player = scene.get_node_or_null("Player") as FirstPersonPlayer
	_world = scene.get_node_or_null("World") as WorldController
	_time = scene.get_node_or_null("GameTime") as GameTime
	if _player == null:
		if lobby == null:
			lobby = VrLobby.new()
			add_child(lobby)
		rig.stand_at(Vector3.ZERO, 0.0)
		return
	if lobby != null:
		lobby.queue_free()
		lobby = null
	drive.leave()
	rig.follow(_player)
	_graphics = scene.get_node("Graphics") as GraphicsController
	_graphics.changed.connect(func(_settings: GraphicsSettings) -> void: _sort_shadows())
	_contact_shadows.clear()
	bench.attach(_world.bench)
	_world.zones.built.connect(_lighten)
	_lighten(scene)
	_shade(_world.zones.garage())
	if display.hud() != null:
		display.hud().use_headset_layout()
	var session: GameSession = scene.get_node("GameSession") as GameSession
	var show_company: Callable = func() -> void:
		if session.is_ready():
			display.watch.company.show_company(session.company)
			display.watch.status.set_cash(session.company.ledger.balance_cents(), session.company.sandbox)
	session.changed.connect(show_company)
	show_company.call()


## Attend que la zone soit entièrement meublée avant de l'alléger.
func _lighten(zone: Node) -> void:
	await get_tree().process_frame
	if is_instance_valid(zone) and VrMode.active:
		VrDetail.lighten(zone)
		if zone != _world.get_parent():
			_shade(zone)


## Taches d'ombre sous les choses, tant que toutes les lumières n'ont pas de
## vraies ombres (trop chères pour le Quest).
func _shade(zone: Node3D) -> void:
	_contact_shadows.append(VrShadows.cast(zone))
	_sort_shadows()


func _sort_shadows() -> void:
	var real: bool = _graphics.current().shadows == GraphicsSettings.Shadows.ALL
	for shadows: VrShadows in _contact_shadows:
		if is_instance_valid(shadows):
			shadows.visible = not real


func _has_player() -> bool:
	return _player != null and is_instance_valid(_player) and _player.is_inside_tree()


## La première vraie position de la tête arrive après quelques images : c'est
## elle qui dit où regarder et si l'on joue assis.
func _place_once() -> void:
	if _placed or rig.head.position.length() < 0.05:
		return
	_placed = true
	rig.guess_height()
	display.watch.set_seated(rig.lift > 0.0)
	if _has_player():
		rig.recenter(_player.global_position, _player.rotation.y)
	else:
		rig.recenter(Vector3.ZERO, 0.0)
	display.bring_panel()


func _toggle_posture() -> void:
	rig.set_seated(rig.lift <= 0.0)
	display.watch.set_seated(rig.lift > 0.0)


func _on_button(button: String) -> void:
	if button == "by_button" or button == "menu_button":
		open_menu()


## Toute l'image au détail maximal pendant qu'on lit.
func _sharpen(reading: bool) -> void:
	if _headset == null or VrMode.tethered or reading == _reading:
		return
	_reading = reading
	_headset.set(&"foveation_level", 0 if reading else FOVEATION)


## Vrai si un casque répond.
func _start_headset() -> bool:
	if not VrLaunch.has_headset():
		print("Pas de casque : la vue reste sur l'écran.")
		return false
	var headset: XRInterface = XRServer.find_interface("OpenXR")
	get_viewport().use_xr = true
	_headset = headset
	# Bords de l'image moins détaillés, là où l'on ne regarde pas.
	if not VrMode.tethered:
		headset.set(&"render_target_size_multiplier", DEFINITION)
		headset.set(&"foveation_level", FOVEATION)
		headset.set(&"foveation_dynamic", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.physics_ticks_per_second = roundi(DEFAULT_RATE)
	if headset.has_signal(&"session_begun"):
		headset.connect(&"session_begun", _on_session_begun.bind(headset))
	if headset.has_signal(&"pose_recentered"):
		headset.connect(&"pose_recentered", recenter)
	# Sur ordinateur, quitter SteamVR ou Quest Link ferme aussi le jeu.
	for ending: StringName in [&"instance_exiting", &"session_loss_pending"]:
		if VrLaunch.is_requested() and headset.has_signal(ending):
			headset.connect(ending, func() -> void: get_tree().quit())
	return true


## La physique suit la cadence du casque, sinon la marche saccade.
func _on_session_begun(headset: XRInterface) -> void:
	var rate: float = float(headset.get(&"display_refresh_rate"))
	Engine.physics_ticks_per_second = roundi(rate if rate > 0.0 else DEFAULT_RATE)
	# Une rue entière à dessiner deux fois : on demande le régime soutenu.
	if headset.has_method(&"set_cpu_level"):
		headset.call(&"set_cpu_level", SUSTAINED_HIGH)
		headset.call(&"set_gpu_level", SUSTAINED_HIGH)
