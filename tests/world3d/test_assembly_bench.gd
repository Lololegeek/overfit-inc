extends GutTest
## Établi du garage : s'y mettre, glisser une pièce, visser, démonter, finir
## et livrer, comme le ferait un joueur à la souris.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D
var _session: GameSession
var _bench: AssemblyBench


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	_session = _main.get_node("GameSession") as GameSession
	_bench = (_main.get_node("World") as WorldController).bench
	_session.company.ledger.credit(100_000_000, &"test", "test", 0)


func _order_pc() -> WorkOrder:
	var gpu: GpuSpec = _session.data.gpus.find(&"rtx_4060")
	var settings: WorkshopSettings = _session.data.workshop
	var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(settings, settings.blueprint(&"pc"), gpu, 1)
	assert_eq(_session.order_machine(&"garage", &"rtx_4060", 1, &"pc", picks), "")
	var order: WorkOrder = _session.company.workshop.active()
	order.dead.clear()
	return order


func _use() -> void:
	(_bench.get_node("Spot") as Interactable).interact()


func _place(mount_id: StringName) -> void:
	assert_true(_bench.stage.place(_bench.stage.part_of(mount_id), mount_id), "On pose %s" % mount_id)


## Tout ce qui peut être posé et fixé l'est.
func _build_all(order: WorkOrder) -> void:
	var moved: bool = true
	while moved:
		moved = false
		for mount: MountDef in order.mounts():
			if order.blocker(mount.id).is_empty():
				_place(mount.id)
				moved = true
				for i: int in mount.points.size():
					while not order.point_done(mount.id, i):
						_bench.stage.work(mount.id, i, 0.5)
						if mount.is_squeezed():
							_bench.stage.stop_work(mount.id)


func test_an_empty_bench_only_jokes() -> void:
	_use()
	assert_false(_bench.is_open())
	assert_true((_main.get_node("Player") as FirstPersonPlayer).is_walking())


func test_sitting_down_and_leaving_gives_the_controls_back() -> void:
	_order_pc()
	assert_not_null(_bench.stage, "Les pièces arrivent sur l'établi.")
	_use()
	assert_true(_bench.is_open())
	assert_true(_bench.camera.is_current())
	var player: FirstPersonPlayer = _main.get_node("Player") as FirstPersonPlayer
	assert_false(player.is_walking())
	_bench.close()
	assert_true(player.is_walking())
	assert_false(_bench.camera.is_current())


func test_dragging_a_part_onto_its_ghost_places_it() -> void:
	var order: WorkOrder = _order_pc()
	_use()
	await wait_seconds(0.8)
	var controls: BenchControls = _bench.controls
	var board: AssemblyPart = _bench.stage.part_of(&"board")
	var cpu: AssemblyPart = _bench.stage.part_of(&"cpu")
	watch_signals(controls)
	controls.grab(cpu)
	assert_signal_emitted(controls, "refused", "Le processeur attend la carte mère.")
	controls.release()
	assert_false(order.is_placed(&"cpu"))
	controls.press(_bench.camera.unproject_position(board.center()))
	assert_eq(controls.held(), board, "On attrape ce qu'on vise.")
	controls._cursor = _bench.camera.unproject_position(_bench.stage.slot_center(&"board"))
	await wait_process_frames(3)
	assert_eq(controls.snapped_slot(), &"board")
	controls.release()
	assert_true(order.is_placed(&"board"))
	var point: Dictionary = _bench.stage.open_points()[0]
	controls.press(_bench.camera.unproject_position(point["at"]))
	assert_eq(controls.mode(), BenchControls.Mode.WORK)
	await wait_seconds(AssemblyStage.FASTEN_SECONDS + 0.3)
	controls.release()
	assert_true(order.point_done(&"board", int(point["index"])), "La vis est serrée.")


func test_a_dropped_part_goes_back_to_the_mat() -> void:
	var order: WorkOrder = _order_pc()
	_use()
	var psu: AssemblyPart = _bench.stage.part_of(&"psu")
	_bench.controls.grab(psu)
	_bench.controls.release()
	assert_false(order.is_placed(&"psu"))
	assert_false(psu.held)


func test_building_and_delivering_a_pc_by_hand() -> void:
	var order: WorkOrder = _order_pc()
	_use()
	_build_all(order)
	assert_true(order.can_test())
	_bench.press_power()
	assert_true(order.tested, _bench.hud.message_text())
	assert_true(_bench.stage.is_powered())
	_build_all(order)
	assert_true(order.can_deliver())
	_bench.deliver()
	assert_eq(_session.company.bought_servers().size(), 1)
	assert_null(_bench.stage, "L'établi est débarrassé.")
	assert_false(_bench.is_open())


func test_a_failed_test_sends_parts_back() -> void:
	var order: WorkOrder = _order_pc()
	order.dead.append(&"psu")
	_use()
	_build_all(order)
	_bench.press_power()
	assert_false(order.tested)
	assert_false(_bench.stage.part_of(&"psu").placed)
	assert_false(_bench.hud.message_text().is_empty())
	assert_false(_bench.stage.is_powered())


func test_taking_out_the_board_empties_it() -> void:
	var order: WorkOrder = _order_pc()
	_build_all(order)
	_bench.stage.take_out(&"board")
	assert_false(order.is_placed(&"ram_1"))
	assert_false(_bench.stage.part_of(&"cpu").placed)


func test_every_plan_fits_on_the_bench() -> void:
	for plan: BlueprintDef in _session.data.workshop.blueprints:
		var gpu: GpuSpec = _session.data.gpus.find(&"h110") if plan.max_gpus() > 0 else null
		var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(_session.data.workshop, plan, gpu, plan.max_gpus())
		var order: WorkOrder = _session.company.workshop.open_order(plan, picks, gpu, plan.max_gpus())
		var stage: AssemblyStage = AssemblyStage.new()
		add_child(stage)
		stage.setup(order)
		var shown: int = 0
		for part: AssemblyPart in stage.parts():
			shown += int(part.visible)
			assert_true(PartModel.exists(part.model), part.model)
		assert_gte(shown, mini(stage.parts().size(), 8), "%s : assez de pièces visibles pour commencer" % plan.id)
		assert_true(stage.part_of(order.next_mount().id).visible, "%s : la première pièce est à portée" % plan.id)
		stage.free()
		_session.company.workshop.close(order, false)
