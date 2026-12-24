class_name AssemblyBench
extends Node3D
## L'établi du garage : le meuble, le montage posé dessus, et tout ce qu'il
## faut pour s'y mettre (caméra, commandes, affichage). Le garage le crée ;
## le PC y envoie les pièces.

signal opened
signal closed
## Phrase à montrer une fois l'établi quitté (HUD du jeu).
signal announced(text: String)
## Son à jouer (voir FeedbackSounds).
signal sounded(sound: StringName)

const ACTION: StringName = &"use_workbench"
const TOP: float = 0.883
## Milieu du tapis, un peu devant le milieu du plateau.
const MAT_Z: float = 0.03
const DEFAULT_TINT: Color = Color(0.86, 0.87, 0.9)
const EMPTY_LINES: Array[String] = [
	"L'établi est vide. Commandez des pièces dans l'appli Monte-Tout, sur le PC.",
	"Rien à monter. Il y a bien une vis par terre, mais elle vient d'ailleurs.",
	"Un établi propre, c'est le signe d'une entreprise sans projet. Monte-Tout peut arranger ça.",
]

var hud: BenchHud = BenchHud.new()
var controls: BenchControls = BenchControls.new()
var camera: BenchCamera = BenchCamera.new()
var tools: BenchTools = BenchTools.new()
var stage: AssemblyStage = null
var _session: GameSession
var _is_open: bool = false
var _by_hand: bool = false
var _shown_id: int = -1
var _spot: Interactable = Interactable.new()
var _lamp: SpotLight3D = SpotLight3D.new()
var _sparks: BenchSparks = BenchSparks.new()


func _init() -> void:
	name = "AssemblyBench"
	position = Vector3(-0.15, 0.0, -0.72)


func _ready() -> void:
	add_child(PartModel.create("workshop/workbench"))
	add_child(_solid(Vector3(1.9, TOP, 0.86), Vector3(0, TOP * 0.5, 0)))
	_spot.name = "Spot"
	_spot.action = ACTION
	_spot.prompt = "Regarder l'établi"
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.9, 1.2, 0.86)
	shape.shape = box
	shape.position.y = 0.75
	_spot.add_child(shape)
	add_child(_spot)
	_lamp.name = "WorkLamp"
	_lamp.position = Vector3(0.25, 2.55, 0.55)
	_lamp.rotation_degrees = Vector3(-74, 12, 0)
	_lamp.spot_range = 3.2
	_lamp.spot_angle = 42.0
	_lamp.light_energy = 2.2
	_lamp.light_color = Color(1.0, 0.95, 0.88)
	_lamp.shadow_enabled = true
	_lamp.visible = false
	add_child(_lamp)
	for child: Node in [camera, tools, controls, hud, _sparks]:
		add_child(child)
	controls.refused.connect(func(reason: String) -> void: hud.say(reason, true))
	controls.hovered.connect(func(part: AssemblyPart) -> void: hud.show_part(stage.order if stage != null else null, part))
	controls.picked.connect(func(part: AssemblyPart) -> void:
		hud.show_part(stage.order, part)
		sounded.emit(&"part_pick"))
	controls.worked.connect(func(mount: MountDef) -> void: sounded.emit(_work_sound(mount)))
	hud.power_pressed.connect(press_power)
	hud.deliver_pressed.connect(deliver)
	hud.cancel_pressed.connect(cancel)
	hud.next_pressed.connect(next_order)
	hud.leave_pressed.connect(close)
	hud.remove_pressed.connect(func(mount_id: StringName) -> void:
		if stage != null and not mount_id.is_empty():
			stage.take_out(mount_id))


func setup(session: GameSession) -> void:
	_session = session


func is_open() -> bool:
	return _is_open


## Met l'établi à jour : montage posé dessus, invite, attente.
func sync(company: Company) -> void:
	var order: WorkOrder = company.workshop.active()
	_spot.prompt = "Monter : %s" % order.title if order != null else "Regarder l'établi"
	if stage != null and (order == null or stage.order != order):
		_clear_stage()
	if order != null and stage == null:
		_show_order(order)
	if _is_open and order == null:
		close()
	elif _is_open:
		hud.refresh(order, company.workshop.orders.size())


## Installe le joueur à l'établi. Faux s'il n'y a rien à monter.
func open(from: Camera3D) -> bool:
	if _is_open or stage == null:
		return false
	_is_open = true
	_lamp.visible = true
	camera.frame(stage.to_global(stage.focus()), stage.radius(), from.global_transform if from != null else global_transform)
	camera.make_current()
	controls.bind(stage, camera, tools)
	controls.enabled = true
	hud.open()
	hud.refresh(stage.order, _session.company.workshop.orders.size())
	opened.emit()
	return true


## En VR, pas de caméra ni de souris : on est debout devant l'établi et les
## mains travaillent directement (voir VrBench).
func open_by_hand() -> void:
	if _is_open or stage == null:
		return
	_is_open = true
	_by_hand = true
	hud.open()
	hud.refresh(stage.order, _session.company.workshop.orders.size())


func close() -> void:
	if not _is_open:
		return
	_is_open = false
	_lamp.visible = false
	controls.drop()
	controls.enabled = false
	hud.close()
	if _by_hand:
		_by_hand = false
		tools.put_away()
		return
	closed.emit()


## Le gros bouton : on allume, et on voit.
func press_power() -> void:
	if stage == null or not stage.order.can_test():
		return
	var report: TestReport = stage.order.run_test(_session.company.workshop.rng)
	stage.apply_test(report)
	hud.say("\n".join(report.lines), not report.passed())
	if report.passed():
		sounded.emit(&"pc_on")
	else:
		sounded.emit(&"pc_fail")
		_sparks.burst(stage.slot_center(report.faults[0]))


func deliver() -> void:
	if stage == null:
		return
	var order: WorkOrder = stage.order
	var line: String = _session.data.workshop.line(&"robot_finish" if order.kind == WorkOrder.KIND_ROBOT else &"finish", _session.company.workshop.rng)
	var error: String = _session.deliver_order(order.id)
	if not error.is_empty():
		hud.say(error, true)
		return
	sounded.emit(&"goal")
	if _is_open:
		hud.say(line)
	announced.emit(line)


func cancel() -> void:
	if stage != null:
		var error: String = _session.cancel_order(stage.order.id)
		if not error.is_empty():
			hud.say(error, true)


## Pose le montage suivant sur l'établi.
func next_order() -> void:
	var orders: Array[WorkOrder] = _session.company.workshop.orders
	if orders.size() > 1:
		var current: WorkOrder = orders[0]
		orders.remove_at(0)
		orders.append(current)
		_session.bring_order(orders[0].id)


static func empty_line(rng: RandomNumberGenerator) -> String:
	return EMPTY_LINES[rng.randi_range(0, EMPTY_LINES.size() - 1)]


func _input(event: InputEvent) -> void:
	if _is_open and not _by_hand and (event.is_action_pressed(InputActions.PAUSE_MENU) or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()


func _unhandled_input(event: InputEvent) -> void:
	if _is_open and not _by_hand and controls.handle(event):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not _is_open or _by_hand:
		return
	camera.advance(delta)
	controls.advance(delta)
	hud.set_work(controls.cursor(), controls.work_progress())


func _show_order(order: WorkOrder) -> void:
	stage = AssemblyStage.new()
	stage.position = Vector3(0, TOP, MAT_Z)
	add_child(stage)
	stage.setup(order, _tint_of(order))
	stage.set_powered(order.tested)
	stage.part_placed.connect(func(_mount: MountDef) -> void: sounded.emit(&"part_snap"))
	stage.point_done.connect(func(_mount: MountDef) -> void: sounded.emit(&"part_click"))
	stage.advanced.connect(_on_advanced)
	if _is_open and not _by_hand:
		controls.bind(stage, camera, tools)
		camera.frame(stage.to_global(stage.focus()), stage.radius(), camera.global_transform)


func _on_advanced() -> void:
	if _is_open:
		hud.refresh(stage.order, _session.company.workshop.orders.size())


func _clear_stage() -> void:
	controls.drop()
	hud.show_part(null, null)
	remove_child(stage)
	stage.queue_free()
	stage = null


func _tint_of(order: WorkOrder) -> Color:
	var line: RobotLine = _session.company.robots.find(order.line_id)
	var chassis: RobotChassis = _session.data.robots.find_chassis(line.chassis_id) if line != null else null
	return chassis.color if chassis != null else DEFAULT_TINT


static func _work_sound(mount: MountDef) -> StringName:
	if mount.is_squeezed():
		return &"paste"
	return &"screw" if AssemblyStage.SCREW_VERBS.has(mount.verb) else &"part_press"


static func _solid(size: Vector3, at: Vector3) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return body
