extends GutTest
## Atelier : commander un kit, monter dans l'ordre, oublier, réparer, livrer.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	_company = Company.create(_data, 5)
	_company.ledger.credit(100_000_000, &"test", "test", 0)


func _order(form: StringName = &"pc", gpu_id: StringName = &"rtx_4060", count: int = 1,
		changes: Dictionary[StringName, StringName] = {}) -> WorkOrder:
	var gpu: GpuSpec = _data.gpus.find(gpu_id)
	var plan: BlueprintDef = _data.workshop.blueprint(form)
	var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(_data.workshop, plan, gpu, count)
	picks.merge(changes, true)
	assert_eq(WorkshopDesk.order_machine(_company, &"garage", gpu_id, count, form, picks, 0, 0), "")
	return _company.workshop.active()


## Monte tout ce qui peut l'être, sauf `skip`.
func _mount_all(order: WorkOrder, skip: Array[StringName] = []) -> void:
	var moved: bool = true
	while moved:
		moved = false
		for mount: MountDef in order.mounts():
			if not skip.has(mount.id) and order.place(mount.id):
				moved = true
				if mount.is_squeezed():
					order.squeeze(mount.id, 0.5, true)
				for i: int in mount.points.size():
					order.fasten(mount.id, i)


func test_ordering_parts_reserves_the_slot_and_builds_nothing_yet() -> void:
	var servers: int = _company.bought_servers().size()
	var order: WorkOrder = _order()
	assert_not_null(order)
	assert_eq(_company.bought_servers().size(), servers, "Rien ne tourne tant que rien n'est monté")
	assert_eq(_company.site_used(&"garage"), 2, "Le PC du garage et la place promise")
	assert_ne(WorkshopDesk.order_machine(_company, &"garage", &"rtx_4060", 1, &"pc", order.picks, 0, 0), "", "Garage plein")


func test_every_blueprint_can_be_finished() -> void:
	for plan: BlueprintDef in _data.workshop.blueprints:
		var gpus: int = plan.max_gpus()
		var gpu: GpuSpec = _data.gpus.find(&"rtx_4060") if gpus > 0 else null
		var order: WorkOrder = _company.workshop.open_order(plan, BuildPlanner.default_picks(_data.workshop, plan, gpu, gpus), gpu, gpus)
		_mount_all(order)
		assert_true(order.can_test(), "%s : tout le nécessaire se monte" % plan.id)
		assert_true(order.run_test(_company.workshop.rng).passed(), String(plan.id))
		_mount_all(order)
		assert_true(order.can_deliver(), "%s se referme" % plan.id)
		assert_eq(order.progress(), 1.0)
		for mount: MountDef in order.mounts():
			assert_false(order.model_of(mount).is_empty(), "%s.%s a un modèle" % [plan.id, mount.id])
			assert_false(mount.hint.is_empty(), "%s.%s a un conseil" % [plan.id, mount.id])
		_company.workshop.close(order, false)


func test_parts_go_in_order() -> void:
	var order: WorkOrder = _order()
	assert_false(order.place(&"cpu"), "Pas de processeur sans carte mère")
	assert_true(order.place(&"board"))
	assert_false(order.place(&"cpu"), "La carte mère n'est pas vissée")
	for i: int in order.mount(&"board").points.size():
		assert_true(order.fasten(&"board", i))
	assert_true(order.place(&"cpu"))
	assert_false(order.place(&"side"), "On ne referme pas avant l'essai")
	assert_eq(order.remove(&"board").size(), 2, "Retirer la carte mère emporte le processeur")


func test_forgotten_paste_overheats_and_the_cooler_comes_back() -> void:
	var order: WorkOrder = _order()
	_mount_all(order, [&"paste"])
	assert_true(order.can_test())
	var report: TestReport = order.run_test(_company.workshop.rng)
	assert_false(report.passed())
	assert_true(report.faults.has(&"paste"))
	assert_true(report.returned.has(&"cooler"), "Il faut soulever le ventirad")
	_mount_all(order)
	assert_true(order.run_test(_company.workshop.rng).passed())


func test_dead_parts_are_swapped_under_warranty() -> void:
	var order: WorkOrder = _order()
	order.dead = [&"psu"]
	_mount_all(order)
	var report: TestReport = order.run_test(_company.workshop.rng)
	assert_eq(report.faults, [&"psu"] as Array[StringName])
	assert_false(order.is_placed(&"atx"), "Son câble revient avec elle")
	_mount_all(order)
	assert_true(order.run_test(_company.workshop.rng).passed(), "La pièce échangée marche")


func test_delivery_puts_the_machine_to_work_with_its_reliability() -> void:
	var order: WorkOrder = _order(&"pc", &"rtx_4060", 1, {&"psu": &"psu_boom"})
	order.dead.clear()
	_mount_all(order)
	order.run_test(_company.workshop.rng)
	assert_ne(WorkshopDesk.deliver(_company, order.id), "", "Il reste la vitre")
	_mount_all(order)
	assert_eq(WorkshopDesk.deliver(_company, order.id), "")
	var server: Deployment = _company.bought_servers()[0]
	assert_almost_eq(server.fail_factor, 1.5, 0.001, "L'alimentation louche se paie en pannes")
	assert_eq(server.site_id, &"garage")
	assert_eq(_company.stats.servers_built, 1)
	assert_true(_company.workshop.can_delegate(&"pc"))


func test_paste_amount_matters() -> void:
	var order: WorkOrder = _order()
	_mount_all(order)
	var good: float = order.fail_factor()
	order.remove(&"paste")
	order.place(&"paste")
	order.squeeze(&"paste", 0.95, true)
	assert_gt(order.fail_factor(), good, "Une tartine n'est pas une noisette")


func test_incompatible_parts_are_refused() -> void:
	var settings: WorkshopSettings = _data.workshop
	var plan: BlueprintDef = settings.blueprint(&"pc")
	var gpu: GpuSpec = _data.gpus.find(&"rtx_5090")
	var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(settings, plan, gpu, 2)
	assert_eq(BuildPlanner.problem(settings, plan, gpu, 2, picks), "", "La configuration conseillée est toujours bonne")
	assert_gte(settings.find(picks[&"psu"]).power, 1200.0)
	picks[&"psu"] = &"psu_750"
	assert_string_contains(BuildPlanner.problem(settings, plan, gpu, 2, picks), "Trop faible")
	picks = BuildPlanner.default_picks(settings, plan, gpu, 1)
	picks[&"cpu"] = &"cpu_coeur"
	assert_string_contains(BuildPlanner.problem(settings, plan, gpu, 1, picks), "Socket")


func test_every_gpu_has_a_valid_default_build() -> void:
	for gpu: GpuSpec in _data.gpus.all():
		for count: int in [1, 2, 4, 8]:
			var plan: BlueprintDef = _data.workshop.blueprint(BuildPlanner.default_form(gpu, count))
			var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(_data.workshop, plan, gpu, count)
			assert_eq(BuildPlanner.problem(_data.workshop, plan, gpu, count, picks), "", "%d × %s" % [count, gpu.id])


func test_the_intern_needs_an_example() -> void:
	assert_ne(WorkshopDesk.delegate(_company, &"garage", &"rtx_4060", 1, 0, 0), "")
	_company.workshop.built[&"pc"] = 1
	assert_eq(WorkshopDesk.delegate(_company, &"garage", &"rtx_4060", 1, 0, 0), "")
	assert_gt(_company.bought_servers()[0].fail_factor, 1.0)


func test_cancel_refunds_a_part() -> void:
	var before: int = _company.ledger.balance_cents()
	var order: WorkOrder = _order()
	assert_eq(WorkshopDesk.cancel(_company, order.id, 0), "")
	assert_lt(_company.ledger.balance_cents(), before)
	assert_eq(_company.site_used(&"garage"), 1)


func test_robot_prototype_unlocks_the_line() -> void:
	var model: ModelSpec = null
	var chassis: RobotChassis = _data.robots.find_chassis(&"aspi")
	for candidate: ModelSpec in _data.models.all():
		if RobotBrain.fits(chassis, candidate, _data.quantizations.find(&"q4")):
			model = candidate
	assert_not_null(model)
	assert_eq(_company.robots.design(_company, "Test", &"aspi", &"menage", model.id, &"q4"), "")
	var line: RobotLine = _company.robots.lines[0]
	assert_ne(WorkshopDesk.build_robots(_company, line.id, 1, 0, 0), "", "Pas de copie sans prototype")
	var plan: BlueprintDef = _data.workshop.blueprint_for_look(&"wheels")
	var picks: Dictionary[StringName, StringName] = BuildPlanner.default_picks(_data.workshop, plan, null, 0)
	picks[&"brain"] = &"brain_ecc"
	assert_eq(WorkshopDesk.order_prototype(_company, line.id, picks, 0), "")
	assert_ne(WorkshopDesk.order_prototype(_company, line.id, picks, 0), "", "Un seul prototype à la fois")
	var order: WorkOrder = _company.workshop.order_for_line(line.id)
	_mount_all(order)
	assert_true(order.run_test(_company.workshop.rng).passed())
	_mount_all(order)
	assert_eq(WorkshopDesk.deliver(_company, order.id), "")
	assert_eq(line.units, 1)
	assert_lt(line.care, 1.0)
	assert_eq(WorkshopDesk.build_robots(_company, line.id, 1, 0, 0), "")


func test_an_order_survives_a_save() -> void:
	var order: WorkOrder = _order(&"pc", &"rtx_4060", 1, {&"paste": &"paste_nutelo"})
	order.place(&"board")
	order.fasten(&"board", 2)
	order.dead = [&"psu"]
	var text: String = JSON.stringify(CompanyCodec.encode(_company))
	var loaded: Company = CompanyCodec.decode(JSON.parse_string(text) as Dictionary, _data)
	var copy: WorkOrder = loaded.workshop.active()
	assert_not_null(copy)
	assert_true(copy.is_placed(&"board"))
	assert_true(copy.point_done(&"board", 2))
	assert_false(copy.point_done(&"board", 0))
	assert_eq(copy.dead, [&"psu"] as Array[StringName])
	assert_eq(copy.picks[&"paste"], &"paste_nutelo")
	assert_eq(copy.site_id, &"garage")
	assert_eq(loaded.site_used(&"garage"), 2)
