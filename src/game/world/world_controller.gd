class_name WorldController
extends Node3D
## Le monde hors du garage : sortir dans la rue, entrer dans les lieux (les
## siens ou ceux à vendre), les boutiques bancales, les objets qui parlent et
## la voiture. Reçoit les interactions avant la scène principale et dit si
## elle s'en est chargée.

signal zone_changed(zone: StringName)
## Un menu du monde (comptoir de boutique) vient de se fermer.
signal menu_closed

## Rappel des touches en s'installant au volant (secondes).
const HINT_SECONDS: float = 7.0
const GARAGE_SPAWN: Vector3 = Vector3(1.8, 0.05, 2.3)
const STATUS_OWNED: Color = Color(0.45, 1.0, 0.6)
const STATUS_FOR_SALE: Color = Color(1.0, 0.85, 0.3)
const CRASH_LINES: Array[String] = [
	"BOUM à %d km/h. L'assurance a répondu « lol ».",
	"Accident à %d km/h. La voiture va bien, le trottoir porte plainte.",
	"%d km/h dans le décor. Le GPS te félicite pour ton « approche disruptive ».",
	"Choc à %d km/h. Un pigeon a tout filmé. Maître Roucoul te contactera.",
	"Tu as testé le mur à %d km/h. Le mur passe le benchmark.",
]
const DENT_LINES: Array[String] = [
	"Quelqu'un est tombé sur la voiture. Bosse n°%d. Il dit que c'était « un pivot ».",
	"Atterrissage sur le toit de la voiture. Bosses : %d. L'alarme, elle, va très bien.",
	"Un stagiaire en chute libre a cabossé la voiture (%d bosses). Il a laissé sa carte de visite.",
]
const SNACK_LINES: Array[String] = [
	"Un pigeon t'a volé ton kebab. Il a l'air très fier de lui.",
	"Le pigeon est reparti avec ton kebab. Il ne paiera pas la sauce.",
	"Vol à l'arraché : un pigeon et ton kebab. Maître Roucoul plaide la faim.",
]
## Boutique dont les achats donnent un en-cas que les pigeons convoitent.
const SNACK_SHOP: StringName = &"kebab_prompt"
## Durée pendant laquelle on a l'en-cas en main (millisecondes).
const SNACK_MSEC: int = 180_000
const PRIVATE_PC_LINES: Array[String] = [
	"Ce PC n'est pas à vous. Achetez le lieu dans l'appli Matos, ou au moins demandez avant.",
	"Mot de passe demandé : « Achète-moi d'abord ». Le lieu est à vendre dans l'appli Matos.",
	"L'écran affiche : « Visite libre. Ne touchez à rien. Surtout pas au clavier. »",
]

## Faux dans les tests : les passages de porte sont instantanés.
var fades: bool = true
var zones: WorldZones = WorldZones.new()
var look: OutdoorLook
var shop_panel: StreetShopPanel = StreetShopPanel.new()
var _session: GameSession
var _player: FirstPersonPlayer
var _hud: GameHud
var _car: OverfitCar = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _busy: bool = false
var _shown_kmh: int = -1
var _hint_left: float = 0.0
## Instant (ms) jusqu'auquel on tient un kebab (0 : rien en main).
var _snack_until: int = 0
## Voiture relue d'une sauvegarde, posée dès que la rue est construite.
var _pending_car: WorldState = null
## Prototypes des gadgets IA du joueur, sur l'étagère du garage.
var _gadget_shelf: GadgetShelf = GadgetShelf.new()
var _robot_showcase: RobotShowcase = RobotShowcase.new()
var _machine_board: MachineBoard = MachineBoard.new()
var _garage_robots: GarageRobots = GarageRobots.new()
var _assistant_tv: AssistantTv = AssistantTv.new()
var _chalk_todo: ChalkTodo = ChalkTodo.new()
## Le Gratte-Cloud, derrière le square (null tant que la rue n'est pas construite).
var _tower_site: TowerSite = null
## Folies achetées, visibles dans la rue et au-dessus.
var _follies: StreetFollies = null
## Établi du garage, où l'on monte machines et robots.
var bench: AssemblyBench = AssemblyBench.new()


func setup(world_data: WorldData, session: GameSession, player: FirstPersonPlayer, hud: GameHud,
		garage: Node3D, environment: Environment) -> void:
	_session = session
	_player = player
	_hud = hud
	_rng.randomize()
	zones.name = "Zones"
	zones.setup(world_data, garage)
	garage.add_child(LooseProps.create(world_data.loose.garage))
	garage.add_child(_gadget_shelf)
	garage.add_child(_robot_showcase)
	garage.add_child(_machine_board)
	_garage_robots.reactions = world_data.people.reactions if world_data.people != null else null
	garage.add_child(_garage_robots)
	garage.add_child(_assistant_tv)
	garage.add_child(_chalk_todo)
	bench.setup(session)
	garage.add_child(bench)
	bench.closed.connect(_on_bench_closed)
	bench.announced.connect(hud.show_toast)
	if session.is_ready():
		_gadget_shelf.sync(session.company)
		_robot_showcase.sync(session.company)
		_machine_board.sync(session.company)
		_garage_robots.sync(session.company)
		_assistant_tv.sync(session.company)
		_chalk_todo.sync(session.company)
		bench.sync(session.company)
	zones.built.connect(_on_zone_built)
	add_child(zones)
	look = OutdoorLook.create(environment)
	add_child(look.sun)
	shop_panel.name = "ShopPanel"
	add_child(shop_panel)
	shop_panel.closed.connect(_on_shop_closed)
	shop_panel.purchased.connect(_on_purchased)
	_session.changed.connect(_on_session_changed)
	_session.world_provider = capture_state
	_session.loaded.connect(_on_session_loaded)


## Place actuelle du joueur et de la voiture, pour la sauvegarde.
func capture_state() -> Dictionary:
	var state: WorldState = WorldState.new()
	state.zone = zones.current
	if _player != null and _player.is_inside_tree() and not is_driving():
		state.has_player = true
		state.player_position = _player.global_position
		state.player_yaw = _player.rotation.y
	if _car != null and _car.is_inside_tree():
		state.has_car = true
		state.car_position = _car.position
		state.car_yaw = _car.rotation.y
		state.car_dents = _car.dents
	elif _pending_car != null:
		state.has_car = true
		state.car_position = _pending_car.car_position
		state.car_yaw = _pending_car.car_yaw
		state.car_dents = _pending_car.car_dents
	return state.to_dict()


## Remet le joueur et la voiture où ils étaient. Une zone inconnue (lieu
## revendu, sauvegarde ancienne) ramène au garage.
func restore_state(values: Dictionary) -> void:
	if values.is_empty():
		return
	var state: WorldState = WorldState.from_dict(values)
	if state.has_car:
		_pending_car = state
		if _car != null:
			_place_car()
	if is_driving():
		stop_driving()
	var target: StringName = state.zone
	if target == WorldZones.STREET:
		zones.street()
	elif String(target).begins_with(WorldZones.OFFICE_PREFIX):
		var site_id: StringName = StringName(String(target).trim_prefix(WorldZones.OFFICE_PREFIX))
		var site: SiteDef = _session.data.infra.find_site(site_id)
		if site == null or zones.office(site_id, site.name) == null:
			target = WorldZones.GARAGE
	elif target != WorldZones.GARAGE:
		target = WorldZones.GARAGE
	zones.show_zone(target)
	look.set_outdoor(target == WorldZones.STREET)
	if state.has_player and target == state.zone:
		_player.teleport(state.player_position, state.player_yaw)
	elif target == WorldZones.GARAGE:
		_player.teleport(GARAGE_SPAWN, 0.0)
	if target == WorldZones.STREET:
		refresh_sites()
	zone_changed.emit(target)


func zone() -> StringName:
	return zones.current


func is_driving() -> bool:
	return _car != null and _car.driving


func is_busy() -> bool:
	return _busy or shop_panel.visible or bench.is_open()


## La voiture de la rue (la rue est construite au besoin).
func car() -> OverfitCar:
	zones.street()
	return _car


## Regard au doigt, quand c'est le conducteur qui tourne la tête.
func look_from_car(relative: Vector2) -> void:
	if is_driving():
		_car.look(relative)


## Menus du jeu ouverts : la voiture ne lit plus les commandes.
func set_paused(paused: bool) -> void:
	if _car != null:
		_car.controls_enabled = not paused


func apply_clock(clock: GameClock) -> void:
	look.apply_clock(clock)
	var hours: float = clock.day_fraction() * GameClock.HOURS_PER_DAY
	WindowView.apply_hour(hours)
	if _car != null:
		_car.show_time(hours)


## Renvoie vrai si l'action concerne le monde et a été traitée ici.
func handle_interaction(action: StringName, source: Node3D) -> bool:
	match action:
		&"enter_street":
			go_to_street_from(zones.data.street.find_kind(&"garage")[0])
		&"enter_garage":
			_travel(WorldZones.GARAGE, GARAGE_SPAWN, 0.0)
		&"enter_site":
			enter_site(_ref_of(source))
		&"leave_office":
			_leave_office()
		&"open_shop":
			open_shop(_ref_of(source))
		&"talk":
			_talk(source)
		&"drive_car":
			start_driving()
		&"grab_prop":
			_player.grabber.grab(source.get_parent() as LooseProp)
		AssemblyBench.ACTION:
			open_bench()
		&"use_computer":
			return _refuse_foreign_computer(source)
		_:
			return false
	return true


func go_to_street_from(building: BuildingDef) -> void:
	zones.street()
	var front: Vector3 = building.door_front()
	var outward: Vector3 = Basis(Vector3.UP, deg_to_rad(building.rotation_y)) * Vector3.BACK
	_travel(WorldZones.STREET, zones.street_point(front + Vector3(0.0, 0.05, 0.0)), atan2(-outward.x, -outward.z))


func enter_site(site_id: StringName) -> void:
	var site: SiteDef = _session.data.infra.find_site(site_id)
	if site == null or zones.office(site_id, site.name) == null:
		_hud.show_toast("Fermé pour inventaire. Depuis 2009.")
		return
	var office: OfficeDef = zones.data.offices.find(site_id)
	_travel(WorldZones.office_zone(site_id), zones.office_origin(site_id) + office.spawn_position(), 0.0)
	if not _owns(site_id):
		_hud.show_toast("Visite libre : %s est à vendre dans l'appli Matos (%s)." % [site.name, Money.format(site.price_cents)])


func open_shop(shop_id: StringName) -> void:
	var shop: StreetShop = _session.data.street.find_shop(shop_id)
	if shop == null or not _session.is_ready():
		_hud.show_toast("Rideau baissé. Un mot : « Parti en séminaire blockchain ».")
		return
	_player.set_locked(true)
	_hud.set_crosshair_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shop_panel.open(shop, _session, _rng)


## Se met à l'établi, s'il y a quelque chose à monter.
func open_bench() -> void:
	if not _session.is_ready() or not _player.is_walking():
		return
	if VrMode.active:
		# Dans le casque, s'approcher suffit : les mains font le reste.
		if bench.stage == null:
			_hud.show_toast(AssemblyBench.empty_line(_rng))
		return
	if not bench.open(get_viewport().get_camera_3d()):
		_hud.show_toast(AssemblyBench.empty_line(_rng))
		return
	_player.set_locked(true)
	_hud.set_crosshair_visible(false)
	_hud.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_bench_closed() -> void:
	_hud.visible = true
	_player.make_camera_current()
	_player.set_locked(false)
	_hud.set_crosshair_visible(true)
	menu_closed.emit()


func start_driving() -> void:
	var vehicle: OverfitCar = car()
	if vehicle == null or not _player.is_walking():
		return
	_player.set_driving(true)
	vehicle.start_driving()
	_hud.set_crosshair_visible(false)
	_shown_kmh = -1
	_hint_left = HINT_SECONDS
	_update_speed_prompt()


func stop_driving() -> void:
	if not is_driving():
		return
	_car.stop_driving()
	var yaw: float = _car.global_rotation.y + PI
	_player.teleport(_car.exit_point(), yaw)
	_player.set_driving(false)
	_hud.set_prompt("")
	_hud.set_crosshair_visible(true)


## Met à jour les panneaux des lieux : « À VOUS » ou « À VENDRE » avec le prix.
func refresh_sites() -> void:
	if not zones.has_street() or not _session.is_ready():
		return
	var buildings: Node = zones.street().get_node("Buildings")
	for building: BuildingDef in zones.data.street.find_kind(&"site"):
		var node: Node = buildings.get_node_or_null("Building_%s" % building.id)
		var site: SiteDef = _session.data.infra.find_site(building.ref)
		if node == null or site == null:
			continue
		var owned: bool = _owns(building.ref)
		var status: Label3D = node.get_node_or_null("Status") as Label3D
		if status != null:
			status.text = "À VOUS" if owned else "À VENDRE · %s" % Money.format(site.price_cents)
			status.modulate = STATUS_OWNED if owned else STATUS_FOR_SALE
		var door: Interactable = node.get_node_or_null("Door") as Interactable
		if door != null:
			door.prompt = "Entrer (chez vous)" if owned else "Visiter (à vendre)"


func _process(delta: float) -> void:
	if is_driving():
		_hint_left = maxf(0.0, _hint_left - delta)
		_update_speed_prompt()


## Dehors, la vitesse s'affiche ; dedans, les compteurs suffisent : on rappelle
## seulement les touches en s'installant, puis on dégage la vue.
func _update_speed_prompt() -> void:
	var inside: bool = _car.inside and not VrMode.active
	var speed: int = absi(_car.kmh())
	var shown: int = (-2 if _hint_left > 0.0 else -3) if inside else speed
	if shown == _shown_kmh:
		return
	_shown_kmh = shown
	if not inside:
		_hud.set_prompt("%d km/h · E (ou main) pour descendre · H pour klaxonner · V : vue du conducteur" % speed)
	else:
		_hud.set_prompt("E pour descendre · H pour klaxonner · V : vue extérieure" if _hint_left > 0.0 else "")


func _travel(target_zone: StringName, target: Vector3, yaw: float) -> void:
	if _busy or not _player.is_walking():
		return
	_busy = true
	_player.set_locked(true)
	if fades:
		await _hud.fade(true).finished
	zones.show_zone(target_zone)
	look.set_outdoor(target_zone == WorldZones.STREET)
	_player.teleport(target, yaw)
	if target_zone == WorldZones.STREET:
		refresh_sites()
	if fades:
		await _hud.fade(false).finished
	_player.set_locked(false)
	_busy = false
	zone_changed.emit(target_zone)


func _leave_office() -> void:
	var building: BuildingDef = zones.data.street.find_ref(&"site", zones.current_site())
	if building == null:
		building = zones.data.street.find_kind(&"garage")[0]
	go_to_street_from(building)


func _talk(source: Node3D) -> void:
	if source == null or not source.has_meta(SceneKit.LINES_META):
		return
	var lines: PackedStringArray = source.get_meta(SceneKit.LINES_META)
	if not lines.is_empty():
		_hud.show_toast(lines[_rng.randi_range(0, lines.size() - 1)])


func _refuse_foreign_computer(source: Node3D) -> bool:
	if source == null or not source.has_meta(OfficeBuilder.SITE_META):
		return false
	var site_id: StringName = source.get_meta(OfficeBuilder.SITE_META)
	if _owns(site_id):
		return false
	_hud.show_toast(PRIVATE_PC_LINES[_rng.randi_range(0, PRIVATE_PC_LINES.size() - 1)])
	return true


func _owns(site_id: StringName) -> bool:
	return _session.is_ready() and _session.company.infra.owns(site_id)


func _ref_of(source: Node3D) -> StringName:
	if source == null or not source.has_meta(BuildingBuilder.REF_META):
		return &""
	return source.get_meta(BuildingBuilder.REF_META)


func _on_zone_built(root: Node3D) -> void:
	if root.name != "Street":
		return
	_car = OverfitCar.create(zones.data.props, zones.data.street.car_color)
	_car.position = zones.data.street.car_position
	_car.rotation_degrees.y = zones.data.street.car_rotation
	root.add_child(_car)
	if _pending_car != null:
		_place_car()
	_car.crashed.connect(_on_car_crashed)
	_car.dented.connect(_on_car_dented)
	var flock: PigeonFlock = root.get_node_or_null("Pigeons") as PigeonFlock
	if flock != null:
		flock.scattered.connect(_on_pigeons_scattered.bind(flock))
	_car.exit_requested.connect(stop_driving)
	_car.view_changed.connect(func(_inside: bool) -> void: _hint_left = HINT_SECONDS)
	_add_street_robots(root)
	_tower_site = TowerSite.create(zones.data.props)
	root.add_child(_tower_site)
	_follies = StreetFollies.create(zones.data.props)
	root.add_child(_follies)
	if _session.is_ready():
		_tower_site.sync(_session.company)
		_follies.sync(_session.company)
	root.add_child(LooseProps.create(zones.data.loose.street))
	var buildings: Node = root.get_node("Buildings")
	for building: BuildingDef in zones.data.street.buildings:
		var door: Interactable = buildings.get_node_or_null("Building_%s/Door" % building.id) as Interactable
		if door == null:
			continue
		match building.kind:
			&"garage":
				door.prompt = "Rentrer au garage"
			&"shop":
				var shop: StreetShop = _session.data.street.find_shop(building.ref)
				door.prompt = "Entrer chez %s" % shop.name if shop != null else "Entrer"
	refresh_sites()


## Les robots fabriqués à l'atelier se promènent dans la rue.
func _add_street_robots(root: Node3D) -> void:
	var people: PeopleCatalog = zones.data.people
	if people == null or people.walkers == null:
		return
	var robots: StreetRobots = StreetRobots.new()
	robots.setup(SidewalkLanes.plan(zones.data.street, people.walkers), people.reactions)
	root.add_child(robots)
	if _session.is_ready():
		robots.sync(_session.company)
		var walkers: StreetWalkers = root.get_node_or_null("Walkers") as StreetWalkers
		if walkers != null:
			walkers.sync_gadgets(_session.company)


func robot_showcase() -> RobotShowcase:
	return _robot_showcase


func machine_board() -> MachineBoard:
	return _machine_board


func garage_robots() -> GarageRobots:
	return _garage_robots


func chalk_todo() -> ChalkTodo:
	return _chalk_todo


func tower_site() -> TowerSite:
	return _tower_site


func follies() -> StreetFollies:
	return _follies


func assistant_tv() -> AssistantTv:
	return _assistant_tv


func gadget_shelf() -> GadgetShelf:
	return _gadget_shelf


func street_walkers() -> StreetWalkers:
	return zones.street().get_node_or_null("Walkers") as StreetWalkers if zones.has_street() else null


func street_robots() -> StreetRobots:
	return zones.street().get_node_or_null("Robots") as StreetRobots if zones.has_street() else null


func _on_car_crashed(speed_kmh: int) -> void:
	_hud.show_toast(CRASH_LINES[_rng.randi_range(0, CRASH_LINES.size() - 1)] % speed_kmh)


func _on_car_dented(count: int) -> void:
	_hud.show_toast(DENT_LINES[_rng.randi_range(0, DENT_LINES.size() - 1)] % count)


func _on_purchased(shop_id: StringName, _item_id: StringName, outcome: StreetOutcome) -> void:
	if shop_id == SNACK_SHOP and outcome.error.is_empty():
		_snack_until = Time.get_ticks_msec() + SNACK_MSEC


func has_snack() -> bool:
	return Time.get_ticks_msec() < _snack_until


func _on_pigeons_scattered(flock: PigeonFlock) -> void:
	if has_snack() and flock.carry_snack():
		_snack_until = 0
		_hud.show_toast(SNACK_LINES[_rng.randi_range(0, SNACK_LINES.size() - 1)])


func _on_shop_closed() -> void:
	_player.set_locked(false)
	_hud.set_crosshair_visible(true)
	menu_closed.emit()


func _place_car() -> void:
	_car.position = _pending_car.car_position
	_car.rotation = Vector3(0.0, _pending_car.car_yaw, 0.0)
	_car.set_dents(_pending_car.car_dents)
	_pending_car = null


func _on_session_loaded() -> void:
	restore_state(_session.loaded_world)


func _on_session_changed() -> void:
	if _session.is_ready():
		_gadget_shelf.sync(_session.company)
		_robot_showcase.sync(_session.company)
		_machine_board.sync(_session.company)
		_garage_robots.sync(_session.company)
		_assistant_tv.sync(_session.company)
		_chalk_todo.sync(_session.company)
		bench.sync(_session.company)
	if _tower_site != null and _session.is_ready():
		_tower_site.sync(_session.company)
		_follies.sync(_session.company)
	var robots: StreetRobots = street_robots()
	if robots != null and _session.is_ready():
		robots.sync(_session.company)
	var walkers: StreetWalkers = street_walkers()
	if walkers != null and _session.is_ready():
		walkers.sync_gadgets(_session.company)
	if zones.current == WorldZones.STREET:
		refresh_sites()
