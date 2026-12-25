extends GutTest
## Une partie jouée avec un faux casque : tourner la tête, montrer du doigt,
## ramasser, s'asseoir au PC, monter une machine à deux mains, conduire.

const COMFORT_PATH: String = "user://test_comfort.cfg"
const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _vr: VrGame
var _main: Node3D
var _session: GameSession
var _player: FirstPersonPlayer
var _headset: FakeHeadset
var _controllers: Array[XRPositionalTracker] = []


func before_each() -> void:
	_headset = FakeHeadset.new()
	_headset.look(Vector3(0, 1.65, 0), 0.0)
	_vr = VrGame.new()
	_vr.first_scene = ""
	_vr.comfort_path = COMFORT_PATH
	add_child_autofree(_vr)
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	_vr.display.canvas.add_child(_main)
	await wait_process_frames(3)
	await wait_physics_frames(3)
	_session = _main.get_node("GameSession") as GameSession
	_player = _main.get_node("Player") as FirstPersonPlayer
	(_main.get("_prologue") as PrologueDirector).skip()
	(_main.get_node("World") as WorldController).fades = false


func after_each() -> void:
	_headset.remove()
	for tracker: XRPositionalTracker in _controllers:
		XRServer.remove_tracker(tracker)
	_controllers.clear()
	if FileAccess.file_exists(COMFORT_PATH):
		DirAccess.remove_absolute(COMFORT_PATH)
	VrMode.stop()
	get_tree().paused = false
	for action: StringName in VrLocomotion.MOVES:
		Input.action_release(action)
	Input.action_release(InputActions.SPRINT)


## Point du monde dans le repère du casque (la pièce du joueur).
func _room(at: Vector3) -> Vector3:
	return _vr.rig.global_transform.affine_inverse() * at


func _room_dir(way: Vector3) -> Vector3:
	return (_vr.rig.global_basis.inverse() * way).normalized()


func _bench() -> AssemblyBench:
	return (_main.get_node("World") as WorldController).bench


func _look_at(target: Vector3) -> void:
	var from: Vector3 = _room(_vr.rig.head.global_position)
	var way: Vector3 = (_room(target) - from).normalized()
	_headset.look(from, atan2(-way.x, -way.z), asin(way.y))


## Pince à un endroit du monde, puis rouvre la main ailleurs.
func _pinch_at(side: int, at: Vector3, ahead: Vector3 = Vector3.FORWARD) -> void:
	_headset.pinch[side] = 0.0
	_headset.reach(side, _room(at), _room_dir(ahead))
	await wait_process_frames(2)
	_headset.pinch[side] = 1.0
	_headset.reach(side, _room(at), _room_dir(ahead))
	await wait_process_frames(2)


func _open_at(side: int, at: Vector3, ahead: Vector3 = Vector3.FORWARD) -> void:
	_headset.pinch[side] = 0.0
	_headset.reach(side, _room(at), _room_dir(ahead))
	await wait_process_frames(2)


func _order_pc() -> WorkOrder:
	_session.company.ledger.credit(100_000_000, &"test", "test", 0)
	var settings: WorkshopSettings = _session.data.workshop
	var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(settings, settings.blueprint(&"pc"),
			_session.data.gpus.find(&"rtx_4060"), 1)
	assert_eq(_session.order_machine(&"garage", &"rtx_4060", 1, &"pc", picks), "")
	var order: WorkOrder = _session.company.workshop.active()
	order.dead.clear()
	return order


## Place le joueur debout devant l'établi, qu'il regarde.
func _stand_at_bench() -> void:
	_player.teleport(_bench().global_position + Vector3(0.0, 0.05, 0.85), 0.0)
	_headset.look(Vector3(0, 1.65, 0), 0.0)
	await wait_physics_frames(3)
	await wait_process_frames(2)


# --- Tête et corps ------------------------------------------------------------------

func test_the_game_runs_inside_the_headset() -> void:
	assert_true(VrMode.active)
	assert_eq(_main.get_world_3d(), _vr.get_world_3d(), "même monde 3D")
	assert_null(_main.get_node_or_null("TouchControls"), "pas de joystick à l'écran")
	assert_almost_eq(_vr.rig.head.global_position.x, _player.global_position.x, 0.05)
	assert_almost_eq(_vr.rig.head.global_position.z, _player.global_position.z, 0.05)
	assert_almost_eq(_vr.rig.head.global_position.y, 1.65, 0.15)


func test_turning_the_head_turns_the_player() -> void:
	_headset.look(Vector3(0, 1.65, 0), 1.2)
	await wait_process_frames(2)
	assert_almost_eq(angle_difference(_player.rotation.y, _vr.rig.yaw()), 0.0, 0.01)
	var camera: Camera3D = _player.get_node("Head/Camera") as Camera3D
	assert_almost_eq(camera.global_position, _vr.rig.head.global_position, Vector3.ONE * 0.01)


func test_walking_in_the_room_walks_in_the_garage() -> void:
	var before: Vector3 = _player.global_position
	for i: int in 20:
		_headset.look(Vector3(0.02 * i, 1.65, 0), 0.0)
		await wait_physics_frames(1)
	await wait_physics_frames(3)
	assert_almost_eq(_player.global_position.distance_to(before), 0.38, 0.08)


func test_leaning_does_not_push_the_body_through_the_bench() -> void:
	await _stand_at_bench()
	_headset.look(Vector3(0, 1.45, -0.45), 0.0)
	await wait_physics_frames(6)
	assert_gt(_player.global_position.z, _bench().global_position.z + 0.6, "le corps reste devant")
	assert_lt(_vr.rig.head.global_position.z, _player.global_position.z - 0.1, "la tête passe au-dessus")


func test_snap_turn_keeps_the_head_in_place() -> void:
	var before: Vector3 = _vr.rig.head.global_position
	var facing: float = _vr.rig.yaw()
	_vr.locomotion.snap(1.0)
	assert_almost_eq(_vr.rig.head.global_position, before, Vector3.ONE * 0.001)
	assert_almost_eq(rad_to_deg(angle_difference(facing, _vr.rig.yaw())), _vr.locomotion.snap_degrees, 0.1)


func test_teleporting_moves_the_player_under_the_head() -> void:
	var goal: Vector3 = _player.global_position + Vector3(0.4, 0.0, 0.6)
	_vr.locomotion.go_to(goal)
	await wait_physics_frames(3)
	assert_almost_eq(Vector2(_player.global_position.x, _player.global_position.z), Vector2(goal.x, goal.z), Vector2.ONE * 0.05)
	assert_almost_eq(Vector2(_vr.rig.head.global_position.x, _vr.rig.head.global_position.z), Vector2(goal.x, goal.z), Vector2.ONE * 0.05)


# --- Se déplacer à mains nues ---------------------------------------------------------

## Pince dans le vide en `at` (repère du casque), puis amène la main `by` plus loin.
func _pull(side: int, at: Vector3, by: Vector3, ahead: Vector3 = Vector3.FORWARD) -> void:
	_headset.pinch[side] = 0.0
	_headset.reach(side, at, ahead)
	await wait_process_frames(2)
	_headset.pinch[side] = 1.0
	_headset.reach(side, at, ahead)
	await wait_process_frames(2)
	_headset.reach(side, at + by, ahead)
	await wait_process_frames(20)


func _let_go(side: int, at: Vector3) -> void:
	_headset.pinch[side] = 0.0
	_headset.reach(side, at)
	await wait_seconds(0.4)


func test_pushing_the_watch_hand_walks() -> void:
	var hand: Vector3 = Vector3(-0.2, 1.15, -0.35)
	var before: Vector3 = _player.global_position
	await _pull(0, hand, Vector3(0, 0, -0.12))
	assert_eq(_vr.locomotion.travel.modes[0], VrHandTravel.Mode.WALK)
	assert_gt(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.9, "pleine marche")
	assert_false(Input.is_action_pressed(InputActions.SPRINT))
	assert_true(_vr.locomotion.travel.views[0].visible, "on voit le joystick")
	var moved: Vector3 = _player.global_position - before
	assert_lt(moved.z, -0.05, "on avance")
	assert_almost_eq(moved.x, 0.0, 0.05)
	_headset.reach(0, hand + Vector3(0, 0, -0.2))
	await wait_process_frames(20)
	assert_true(Input.is_action_pressed(InputActions.SPRINT), "plus loin, on court")
	await _let_go(0, hand)
	assert_eq(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.0, "on s'arrête en ouvrant la main")
	assert_false(Input.is_action_pressed(InputActions.SPRINT))
	assert_false(_vr.locomotion.travel.views[0].visible)


func test_looking_aside_does_not_bend_the_walk() -> void:
	await _pull(0, Vector3(-0.2, 1.15, -0.35), Vector3(0, 0, -0.12))
	_headset.look(Vector3(0, 1.65, 0), deg_to_rad(60.0))
	await wait_physics_frames(3)
	var before: Vector3 = _player.global_position
	await wait_physics_frames(10)
	var way: Vector3 = _player.global_position - before
	assert_lt(way.z, -0.05, "toujours vers où la main pousse")
	assert_lt(absf(way.x), absf(way.z) * 0.35)
	await _let_go(0, Vector3(-0.2, 1.15, -0.35))


func test_a_blink_of_the_tracking_does_not_stop_the_walk() -> void:
	var hand: Vector3 = Vector3(-0.2, 1.15, -0.35)
	await _pull(0, hand, Vector3(0, 0, -0.12))
	_headset.pinch[0] = 0.0
	_headset.reach(0, hand + Vector3(0, 0, -0.12))
	await wait_process_frames(2)
	assert_gt(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.9)
	_headset.lose(0)
	await wait_seconds(0.4)
	assert_eq(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.0, "main perdue : on s'arrête")


func test_pulling_the_other_hand_aside_turns_once() -> void:
	# Main vers le sol : avant, viser le sol empêchait de tourner.
	var before: float = _vr.rig.yaw()
	var hand: Vector3 = Vector3(0.2, 1.15, -0.35)
	await _pull(1, hand, Vector3(0.1, 0, 0), Vector3(0, -0.5, -1).normalized())
	assert_eq(_vr.locomotion.travel.modes[1], VrHandTravel.Mode.TURN)
	assert_almost_eq(rad_to_deg(angle_difference(before, _vr.rig.yaw())), -30.0, 1.0, "un seul cran, vers la droite")
	assert_eq(_vr.locomotion.arcs[1].landing, Vector3.INF, "pas de téléportation en même temps")
	await _let_go(1, hand)


func test_the_other_hand_teleports_when_held_on_the_floor() -> void:
	var before: Vector3 = _player.global_position
	var hand: Vector3 = Vector3(0.2, 0.95, -0.3)
	await _pull(1, hand, Vector3.ZERO, Vector3(0, -1, -0.5).normalized())
	await wait_seconds(0.4)
	assert_eq(_vr.locomotion.travel.modes[1], VrHandTravel.Mode.TELEPORT)
	var goal: Vector3 = _vr.locomotion.arcs[1].landing
	assert_ne(goal, Vector3.INF)
	_headset.pinch[1] = 0.0
	_headset.reach(1, hand, Vector3(0, -1, -0.5).normalized())
	await wait_physics_frames(4)
	assert_gt(_player.global_position.distance_to(before), 0.2)


func test_walking_by_hand_can_be_turned_off() -> void:
	_vr.comfort.hand_walk = false
	await _pull(0, Vector3(-0.2, 1.15, -0.35), Vector3(0, 0, -0.12))
	assert_eq(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.0)
	assert_ne(_vr.locomotion.travel.modes[0], VrHandTravel.Mode.WALK)
	await _let_go(0, Vector3(-0.2, 1.15, -0.35))


func test_a_seated_player_sees_from_standing_height() -> void:
	_headset.look(Vector3(0, 1.1, 0), 0.0)
	await wait_process_frames(2)
	_vr.display.watch.posture_toggled.emit()
	await wait_physics_frames(30)
	assert_almost_eq(_vr.rig.head.global_position.y - _player.global_position.y, VrRig.STANDING_EYES, 0.05)


func test_small_things_vanish_sooner_in_the_headset() -> void:
	var small: MeshInstance3D = MeshInstance3D.new()
	small.mesh = BoxMesh.new()
	small.scale = Vector3.ONE * 0.2
	var large: MeshInstance3D = MeshInstance3D.new()
	large.mesh = BoxMesh.new()
	large.scale = Vector3.ONE * 10.0
	var zone: Node3D = Node3D.new()
	zone.add_child(small)
	zone.add_child(large)
	add_child_autofree(zone)
	assert_eq(VrDetail.lighten(zone), 1)
	assert_between(small.visibility_range_end, 8.0, 16.0)
	assert_eq(large.visibility_range_end, 0.0, "les façades restent visibles de loin")


# --- Mains et monde -------------------------------------------------------------------

func test_pinching_a_door_opens_it() -> void:
	watch_signals(EventBus)
	var computer: Interactable = _main.get_node("Garage/Interactables/Computer") as Interactable
	var at: Vector3 = (computer.get_child(0) as Node3D).global_position
	await _pinch_at(1, at)
	assert_signal_emitted(EventBus, "interaction_requested")


func test_sitting_at_the_computer_brings_the_screen() -> void:
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()
	await wait_process_frames(4)
	assert_true(_vr.rig.is_seated())
	assert_true(_vr.display.panel.visible)
	assert_lt(_vr.display.panel.global_position.distance_to(_vr.rig.head.global_position), 1.2)
	_vr.open_menu()
	await wait_seconds(0.8)
	assert_false(_vr.rig.is_seated(), "menu : on se lève")
	assert_false(_vr.display.panel.visible)


func test_a_finger_clicks_the_floating_screen() -> void:
	_vr.open_menu()
	await wait_process_frames(3)
	var pause: PauseMenu = _main.get_node("PauseMenu") as PauseMenu
	assert_true(pause.is_open())
	var resume: Button = null
	for node: Node in pause.find_children("*", "Button", true, false):
		if (node as Button).is_visible_in_tree():
			resume = node as Button
			break
	var screen: VrScreen = _vr.display.panel
	var pixel: Vector2 = resume.get_global_rect().get_center()
	var local: Vector2 = (pixel - screen.region.get_center()) * screen.pixel_size
	var at: Vector3 = screen.global_transform * Vector3(local.x, -local.y, 0.0)
	var out: Vector3 = screen.global_basis.z.normalized()
	for depth: float in [0.06, 0.03, 0.012, -0.004, -0.004, 0.03, 0.06]:
		_headset.touch(1, _room(at + out * depth), _room_dir(-out))
		await wait_process_frames(2)
	assert_false(pause.is_open(), "« %s » pressé du doigt" % resume.text)


func test_the_keyboard_types_in_a_field() -> void:
	_vr.open_menu()
	var field: LineEdit = LineEdit.new()
	field.custom_minimum_size = Vector2(300, 40)
	_main.get_node("PauseMenu").add_child(field)
	await wait_process_frames(2)
	assert_false(_vr.display.keyboard.screen.visible)
	field.edit()
	await wait_process_frames(2)
	var keyboard: VrKeyboard = _vr.display.keyboard
	assert_true(keyboard.screen.visible)
	for letter: String in "mamiee":
		keyboard.press(letter)
	keyboard.erase()
	assert_eq(field.text, "Mamie", "majuscule au début, et on peut effacer")
	keyboard.validate()
	await wait_process_frames(2)
	assert_false(keyboard.screen.visible)


func test_grabbing_and_throwing_a_prop() -> void:
	var prop: LooseProp = null
	for node: Node in _main.get_node("Garage").find_children("*", "LooseProp", true, false):
		if (node as LooseProp).can_carry():
			prop = node as LooseProp
			break
	assert_not_null(prop)
	var at: Vector3 = prop.global_transform * LooseProp.visual_bounds(prop.get_child(0) as Node3D).get_center()
	await _pinch_at(1, at)
	assert_eq(_vr.grabber.held(_vr.rig.right), prop)
	for i: int in 24:
		_headset.reach(1, _room(at + Vector3(0, 0.03 * i, 0)))
		await wait_physics_frames(1)
	assert_gt(prop.global_position.y, at.y + 0.2, "l'objet suit la main")
	await _open_at(1, at + Vector3(0, 0.7, 0))
	await wait_physics_frames(2)
	assert_null(_vr.grabber.held(_vr.rig.right))
	assert_eq(prop.gravity_scale, 1.0)


# --- Établi ----------------------------------------------------------------------------

func test_walking_up_to_the_bench_is_enough() -> void:
	_order_pc()
	await _stand_at_bench()
	assert_true(_bench().is_open())
	assert_true(_player.is_walking(), "on garde ses jambes")
	assert_true(_vr.bench.steps.visible and _vr.bench.power.visible)
	_player.teleport(_bench().global_position + Vector3(1.6, 0.05, 2.4), 0.0)
	await wait_physics_frames(3)
	await wait_process_frames(2)
	assert_false(_bench().is_open())


func test_building_a_whole_pc_with_two_hands() -> void:
	var order: WorkOrder = _order_pc()
	await _stand_at_bench()
	var stage: AssemblyStage = _bench().stage
	var guard: int = 0
	while not order.can_test() or order.next_mount() != null:
		guard += 1
		if guard > 90:
			break
		var step: MountDef = order.next_mount()
		if step == null:
			break
		if not order.is_placed(step.id):
			var part: AssemblyPart = stage.part_of(step.id)
			await wait_seconds(0.32)
			await _pinch_at(1, part.center(), Vector3.DOWN)
			assert_eq(_vr.bench.held_part(_vr.rig.right), part, "la main tient %s" % step.label)
			if _vr.bench.held_part(_vr.rig.right) != part:
				break
			var goal: Vector3 = stage.slot_center(step.id)
			for i: int in 10:
				_headset.reach(1, _room(goal), _room_dir(Vector3.DOWN))
				await wait_process_frames(2)
			assert_ne(_vr.bench.snapped_slot(_vr.rig.right), &"", "%s s'aimante" % step.label)
			await _open_at(1, goal, Vector3.DOWN)
			continue
		var point: Dictionary = {}
		for open: Dictionary in stage.open_points():
			if (open["mount"] as MountDef).id == step.id:
				point = open
				break
		if step.is_squeezed() or AssemblyStage.SCREW_VERBS.has(step.verb):
			await _pinch_at(0, point["at"], Vector3.DOWN)
			assert_eq(_vr.bench.job(_vr.rig.left), VrBench.Job.TOOL)
		else:
			_headset.pinch[0] = 0.0
			_headset.touch(0, _room(point["at"]), _room_dir(Vector3.DOWN))
		var waited: int = 0
		while not order.point_done(step.id, int(point["index"])) and waited < 400:
			waited += 1
			await wait_process_frames(1)
		_headset.pinch[0] = 0.0
		_headset.reach(0, Vector3(-0.3, 1.0, 0.3))
		await wait_process_frames(2)
	assert_null(order.next_mount(), "tout est monté à la main")
	assert_true(order.can_test())
	# Le gros bouton rouge, de l'index.
	var cap: Vector3 = _vr.bench.power.global_position
	for height: float in [0.1, 0.05, 0.03, 0.02, 0.02]:
		_headset.touch(1, _room(cap + Vector3(0, height, 0)), _room_dir(Vector3.DOWN))
		await wait_process_frames(2)
	assert_true(order.tested, "le bouton allume la machine")


func test_losing_sight_of_a_hand_puts_the_part_back() -> void:
	_order_pc()
	await _stand_at_bench()
	var stage: AssemblyStage = _bench().stage
	var part: AssemblyPart = stage.part_of(stage.order.next_mount().id)
	await wait_seconds(0.3)
	await _pinch_at(1, part.center(), Vector3.DOWN)
	assert_true(part.held)
	_headset.lose(1)
	await wait_process_frames(3)
	assert_false(part.held)
	assert_true(_vr.rig.right.busy == null)


func test_turning_the_case_by_hand() -> void:
	_order_pc()
	await _stand_at_bench()
	var stage: AssemblyStage = _bench().stage
	var slot: Node3D = stage.slot(stage.order.mounts()[0].id)
	var before: Basis = slot.global_basis
	stage.turn(0.5)
	assert_almost_eq(slot.global_basis.get_rotation_quaternion().angle_to(before.get_rotation_quaternion()), 0.5, 0.01)


# --- Ombres ------------------------------------------------------------------------------

func test_things_on_the_floor_have_a_contact_shadow() -> void:
	var garage: Node3D = (_main.get_node("World") as WorldController).zones.garage()
	var shadows: VrShadows = garage.get_node("ContactShadows") as VrShadows
	assert_gt(shadows.still_count(), 8, "les meubles")
	var before: int = shadows.moving_count()
	assert_gt(before, 0, "les objets libres")
	var ball: LooseProp = garage.find_children("*", "LooseProp", true, false)[0] as LooseProp
	ball.freeze = true
	ball.global_position += Vector3.UP * 5.0
	await wait_physics_frames(2)
	await wait_process_frames(2)
	assert_eq(shadows.moving_count(), before - 1, "l'ombre s'efface quand l'objet monte")


# --- Voiture -----------------------------------------------------------------------------

func test_driving_with_the_wheel_and_the_lever() -> void:
	var world: WorldController = _main.get_node("World") as WorldController
	world.go_to_street_from(world.zones.data.street.find_kind(&"site")[0])
	await wait_physics_frames(5)
	var ranges: float = _farthest_interior(world)
	world.start_driving()
	await wait_process_frames(3)
	assert_true(_vr.drive.is_driving())
	var car: OverfitCar = world.car()
	assert_false(car.body().visible, "on voit l'habitacle")
	assert_lt(_farthest_interior(world), ranges * 0.7, "au volant, les intérieurs s'effacent plus tôt")
	var eyes: Vector3 = car.to_local(_vr.rig.head.global_position)
	assert_almost_eq(eyes, CarCabin.EYES, Vector3.ONE * 0.05)
	assert_gt((-_vr.rig.head.global_basis.z).dot(car.global_basis.z), 0.98, "on regarde devant")
	await _pinch_at(1, _vr.drive.knob(), car.global_basis.z)
	await _hold_lever(car, 0.12)
	assert_gt(_vr.drive.lever.position, 0.9)
	assert_gt(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.9)
	_headset.pinch[1] = 0.0
	await _hold_lever(car, 0.2)
	assert_gt(_vr.drive.lever.position, 0.9, "lâché, le levier garde l'allure")
	car.crashed.emit(30)
	assert_true(_vr.drive.lever.is_neutral(), "un choc le ramène au point mort")
	_vr.open_menu()
	await wait_process_frames(2)
	world.stop_driving()
	await wait_process_frames(3)
	assert_false(_vr.drive.is_driving())
	assert_true(car.body().visible)
	assert_almost_eq(_farthest_interior(world), ranges, 0.01, "et reviennent à pied")
	assert_false(_vr.rig.is_seated())


func _farthest_interior(world: WorldController) -> float:
	var farthest: float = 0.0
	for interior: Node in world.zones.street().find_children("Interior", "Node3D", true, false):
		for item: Node in interior.find_children("*", "MeshInstance3D", true, false):
			farthest = maxf(farthest, (item as MeshInstance3D).visibility_range_end)
	return farthest


func _hold_lever(car: OverfitCar, push: float) -> void:
	var knob: Vector3 = car.to_global(CarCabin.LEVER_AT + Vector3(0, 0.17, push))
	_headset.reach(1, _room(knob), _room_dir(car.global_basis.z))
	await wait_process_frames(1)


# --- Confort ------------------------------------------------------------------------------

func _stick(side: int, push: Vector2) -> void:
	var tracker: XRControllerTracker = XRServer.get_tracker(VrHand.TRACKERS[side]) as XRControllerTracker
	if tracker == null:
		tracker = XRControllerTracker.new()
		tracker.name = VrHand.TRACKERS[side]
		XRServer.add_tracker(tracker)
		_controllers.append(tracker)
	_headset.lose(side)
	tracker.set_pose(&"grip", Transform3D(Basis.IDENTITY, Vector3(0.2 * (side * 2 - 1), 1.1, -0.3)), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	tracker.set_input(&"primary", push)


# --- Embêter les gens ------------------------------------------------------------------

func _reactions() -> ReactionCatalog:
	return (_main.get_node("World") as WorldController).zones.data.people.reactions


## Pose un passant immobile à `distance` devant les yeux du joueur, dans la rue.
func _meet_someone(distance: float) -> StreetWalker:
	var world: WorldController = _main.get_node("World") as WorldController
	world.go_to_street_from(world.zones.data.street.find_kind(&"garage")[0])
	await wait_physics_frames(5)
	var walkers: StreetWalkers = world.street_walkers()
	walkers.set_process(false)
	for other: StreetWalker in walkers.walkers():
		other.position = Vector3(0, 0.05, 400)
	var walker: StreetWalker = walkers.walkers()[0]
	var ahead: Vector3 = -_vr.rig.head.global_basis.z
	ahead.y = 0.0
	walker.global_position = _player.global_position + ahead.normalized() * distance
	await wait_process_frames(3)
	return walker


func test_giving_the_finger_to_a_passerby() -> void:
	var walker: StreetWalker = await _meet_someone(2.5)
	var witness: StreetWalker = _main.get_node("World").call("street_walkers").walkers()[1]
	witness.global_position = walker.global_position + Vector3(1.5, 0, 0)
	_headset.show(1, Vector3(0.1, 1.45, -0.4), [false, true, false, false] as Array[bool])
	await wait_seconds(0.5)
	assert_true(walker.reactive.is_busy(), "il l'a vu")
	assert_eq(walker.reactive.current, _reactions().find(&"person", &"finger", 0))
	assert_false(_vr.rig.right.pinch.held, "un signe n'est pas un pincement")
	await wait_seconds(1.2)
	assert_eq(witness.reactive.current, _reactions().find(&"person", &"witness", 0), "un voisin commente")
	# Dos tourné, plus personne ne le voit.
	assert_not_null(_vr.social.seen(VrSocial.SIGHT))
	_headset.look(Vector3(0, 1.65, 0), PI)
	await wait_process_frames(3)
	assert_null(_vr.social.seen(1.0))


func test_waving_to_a_passerby() -> void:
	var walker: StreetWalker = await _meet_someone(2.5)
	for frame: int in 90:
		_headset.show(1, Vector3(0.15 + sin(float(frame) * 0.2) * 0.07, 1.5, -0.35), [true, true, true, true] as Array[bool])
		await wait_process_frames(1)
	assert_eq(walker.reactive.current, _reactions().find(&"person", &"wave", 0))


func test_touching_then_slapping_a_passerby() -> void:
	var walker: StreetWalker = await _meet_someone(0.6)
	var chest: Vector3 = _room(walker.global_position + Vector3(0, 1.25, 0))
	_headset.touch(1, chest + Vector3(0, 0, 0.45))
	await wait_seconds(0.3)
	for step: int in 40:
		_headset.touch(1, chest + Vector3(0, 0, 0.45 - 0.008 * step))
		await wait_process_frames(1)
	assert_eq(walker.reactive.current, _reactions().find(&"person", &"touch", 0), "effleuré du doigt")
	_headset.touch(1, chest + Vector3(0.5, 0, 0))
	await wait_seconds(1.6)
	for step: int in 8:
		_headset.touch(1, chest + Vector3(0.5 - 0.07 * step, 0, 0))
		await wait_process_frames(1)
	assert_eq(walker.reactive.current, _reactions().find(&"person", &"slap", 0), "gifle : il s'effondre")


func test_the_view_darkens_only_while_sliding() -> void:
	_stick(0, Vector2(0, 1))
	await wait_seconds(0.5)
	assert_gt(_vr.rig.vignette.amount(), 0.8, "bords sombres en marchant au joystick")
	assert_almost_eq(_vr.rig.vignette.opening(), VrVignette.OPENINGS[VrComfort.Shield.MEDIUM], 5.0)
	_stick(0, Vector2.ZERO)
	await wait_seconds(1.6)
	assert_false(_vr.rig.vignette.visible, "rien à l'arrêt")


func test_comfort_settings_apply_and_are_kept() -> void:
	_vr.open_menu()
	await wait_process_frames(2)
	var menu: PauseMenu = _main.get_node("PauseMenu") as PauseMenu
	menu.show_comfort()
	menu.comfort_panel().choose(VrComfortPanel.TURNING, VrComfort.Turning.SMOOTH)
	menu.comfort_panel().choose(VrComfortPanel.SHIELD, VrComfort.Shield.OFF)
	assert_true(_vr.locomotion.smooth)
	var kept: VrComfort = VrComfortStore.open(COMFORT_PATH)
	assert_eq(kept.turning, VrComfort.Turning.SMOOTH)
	assert_eq(kept.shield, VrComfort.Shield.OFF)
	menu.resume_requested.emit()
	await wait_process_frames(2)
	var before: float = _vr.rig.yaw()
	_stick(1, Vector2(1, 0))
	await wait_seconds(0.4)
	assert_lt(angle_difference(before, _vr.rig.yaw()), -0.3, "on tourne en continu vers la droite")
	assert_false(_vr.rig.vignette.visible, "anti-nausée coupée")


func test_left_handed_players_get_the_other_layout() -> void:
	_vr.comfort.left_handed = true
	await wait_process_frames(1)
	assert_eq(_vr.rig.main_hand(), _vr.rig.left)
	_stick(1, Vector2(0, 1))
	await wait_process_frames(3)
	assert_gt(Input.get_action_strength(InputActions.MOVE_FORWARD), 0.8, "on marche du joystick droit")
	_stick(1, Vector2.ZERO)
	var before: float = _vr.rig.yaw()
	_stick(0, Vector2(1, 0))
	await wait_process_frames(3)
	assert_almost_eq(angle_difference(before, _vr.rig.yaw()), -deg_to_rad(30.0), 0.02, "on tourne du gauche")
	# La montre s'allume au poignet droit, dos de la main vers les yeux.
	_stick(0, Vector2.ZERO)
	_headset.look(Vector3(0, 1.65, 0), 0.0, -0.6)
	_headset.touch(1, Vector3(-0.05, 1.32, -0.3), Vector3(-1, 0.1, 0.1).normalized(), Vector3(0, -0.2, 0.9))
	await wait_seconds(0.5)
	assert_true(_vr.display.watch.is_shown(), "montre à droite")
