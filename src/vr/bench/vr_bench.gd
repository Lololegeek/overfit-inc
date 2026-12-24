class_name VrBench
extends Node3D
## Monter les machines avec ses mains. On s'approche de l'établi et tout est là,
## à taille réelle : on pince une pièce, on l'approche de son fantôme, elle
## s'aligne et s'enclenche quand on la lâche ; on visse au tournevis, on presse
## la seringue, on enfonce les connecteurs du doigt, on fait tourner la machine
## en l'empoignant, et on allume avec le gros bouton.

## Distance horizontale de la tête à l'établi pour s'y mettre et le quitter.
const ENTER: float = 1.15
const LEAVE: float = 1.7
const GRAB_REACH: float = 0.055
const FAR_REACH: float = 1.8
## Une pièce s'oriente dès ALIGN, s'aimante à SNAP (mètres).
const ALIGN: float = 0.2
const SNAP: float = 0.055
## Tirer une pièce posée de cette distance la démonte.
const PULL: float = 0.07
const FINGER_REACH: float = 0.028
const TOOL_REACH: float = 0.05
const PANEL_PIXEL: float = 0.00095
## Taille des mains autour de la machine pour la faire tourner.
const TURN_REACH: float = 0.12

enum Job { NONE, PART, PULLING, TOOL, TURNING, IDLE }

var bench: AssemblyBench = null
var power: VrPushButton = VrPushButton.create("ALLUMER", Color(0.95, 0.2, 0.25), 0.036)
var send: VrPushButton = VrPushButton.create("LIVRER", Color(0.25, 0.85, 0.5), 0.036)
var steps: VrScreen
var advice: VrScreen
var buttons: VrScreen
var _rig: VrRig
var _jobs: Array[VrBenchHand] = [VrBenchHand.new(), VrBenchHand.new()]


func setup(rig: VrRig, canvas: SubViewport) -> void:
	name = "Bench"
	_rig = rig
	steps = _screen(canvas)
	advice = _screen(canvas)
	buttons = _screen(canvas)
	buttons.set_backing(0.85)
	for button: VrPushButton in [power, send]:
		add_child(button)
		button.visible = false
	power.pressed.connect(func() -> void: bench.press_power())
	send.pressed.connect(func() -> void: bench.deliver())


## L'établi de la partie en cours.
func attach(target: AssemblyBench) -> void:
	bench = target
	bench.hud.use_headset_layout()
	global_transform = bench.global_transform
	power.position = Vector3(0.62, AssemblyBench.TOP, 0.36)
	send.position = Vector3(0.78, AssemblyBench.TOP, 0.36)


func is_working() -> bool:
	return is_instance_valid(bench) and bench.is_open()


func touchable() -> Array[VrScreen]:
	var result: Array[VrScreen] = []
	if is_working():
		result.append(buttons)
	return result


## Une image de travail. `allowed` : à pied et sans menu ouvert.
func advance(allowed: bool, delta: float) -> void:
	if not is_instance_valid(bench) or not bench.is_inside_tree():
		return
	var gap: Vector3 = bench.global_position - _rig.head.global_position
	gap.y = 0.0
	if not bench.is_open():
		if allowed and gap.length() < ENTER and bench.stage != null and bench.is_visible_in_tree():
			bench.open_by_hand()
	elif not allowed or gap.length() > LEAVE:
		bench.close()
	var working: bool = is_working() and bench.stage != null
	_show(working)
	for hand: VrHand in _rig.hands:
		if working:
			_work(hand, delta)
		else:
			_drop(hand)
	if working:
		_push_buttons()


## Ce que fait cette main à l'établi.
func job(hand: VrHand) -> Job:
	return _jobs[hand.side].job


func held_part(hand: VrHand) -> AssemblyPart:
	return _jobs[hand.side].part if _jobs[hand.side].job == Job.PART else null


func snapped_slot(hand: VrHand) -> StringName:
	return _jobs[hand.side].snap


# --- Une main ---------------------------------------------------------------------------

func _work(hand: VrHand, delta: float) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	if state.stage != bench.stage:
		_drop(hand)
		state.stage = bench.stage
	if hand.busy != null and hand.busy != self:
		_finger_off(hand)
		return
	if hand.busy == self and not hand.grab.held:
		_finish(hand)
		return
	match state.job:
		Job.PART:
			_carry(hand, delta)
		Job.PULLING:
			_pull(hand)
		Job.TOOL:
			_use_tool(hand, delta)
		Job.TURNING:
			_turn(hand)
		Job.NONE:
			if hand.pose.valid and hand.grab.started and _over_bench(hand):
				_begin(hand)
			else:
				_use_finger(hand, delta)


func _begin(hand: VrHand) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	_finger_off(hand)
	hand.busy = self
	state.start = hand.hold_frame()
	var tip: Vector3 = hand.pinch_point()
	# Une vis à portée : la main tient le bon outil.
	if not _point_near(tip, TOOL_REACH, true).is_empty():
		state.job = Job.TOOL
		hand.pulse()
		return
	var part: AssemblyPart = part_near(tip)
	if part == null:
		part = _part_aimed(hand)
	if part == null:
		state.job = Job.TURNING if _near_machine(tip) else Job.IDLE
		state.angle = _angle_of(tip)
		return
	state.part = part
	bench.controls.hovered.emit(part)
	if part.placed:
		state.job = Job.PULLING
		return
	_hold(hand, part)


func _hold(hand: VrHand, part: AssemblyPart) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	state.job = Job.PART
	state.part = part
	state.snap = &""
	bench.stage.hold(part)
	var frame: Transform3D = hand.hold_frame()
	var now: Transform3D = part.global_transform
	# Prise de loin, ou très à côté : le milieu de la pièce vient dans la main.
	if part.center().distance_to(frame.origin) > _reach_of(part):
		now.origin += frame.origin - part.center()
	state.offset = frame.affine_inverse() * now
	hand.pulse()
	bench.controls.picked.emit(part)
	if bench.stage.open_slots(part).is_empty():
		bench.controls.refused.emit(bench.stage.order.blocker(part.mount_id))


## La pièce suit la main, puis s'aligne à l'approche de sa place.
func _carry(hand: VrHand, delta: float) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	var part: AssemblyPart = state.part
	var wanted: Transform3D = hand.hold_frame() * state.offset
	var center: Vector3 = wanted * part.bounds().get_center()
	var near: StringName = &""
	var gap: float = INF
	for mount_id: StringName in bench.stage.open_slots(part):
		var distance: float = bench.stage.slot_center(mount_id).distance_to(center)
		if distance < gap:
			gap = distance
			near = mount_id
	var reach: float = SNAP + _size_bonus(part)
	if gap < ALIGN + reach:
		var place: Transform3D = bench.stage.slot(near).global_transform
		var close: float = smoothstep(0.0, 1.0, 1.0 - clampf((gap - reach * 0.6) / ALIGN, 0.0, 1.0))
		var turned: Transform3D = AssemblyPart.blend(Transform3D(wanted.basis, Vector3.ZERO), Transform3D(place.basis, Vector3.ZERO), close)
		wanted = Transform3D(turned.basis, center - turned.basis * part.bounds().get_center())
		if gap < reach:
			# Aimantée : elle flotte juste devant son logement, un peu tirée par la main.
			wanted.origin = place.origin.lerp(wanted.origin, 0.22)
	var snap: StringName = near if gap < reach else &""
	if snap != state.snap:
		state.snap = snap
		bench.stage.heat_ghost(snap)
		if not snap.is_empty():
			hand.pulse(0.6, 0.03)
	part.global_transform = AssemblyPart.blend(part.global_transform, wanted, 1.0 - exp(-26.0 * delta))


## Tirer franchement sur une pièce posée la démonte et la met dans la main.
func _pull(hand: VrHand) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	if hand.pinch_point().distance_to(state.start.origin) < PULL:
		return
	var part: AssemblyPart = state.part
	bench.stage.take_out(part.mount_id)
	_hold(hand, part)


## Le tournevis (ou la seringue) au bout des doigts, tant qu'on pince.
func _use_tool(hand: VrHand, delta: float) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	var point: Dictionary = _point_near(hand.pinch_point(), TOOL_REACH, true)
	_switch_point(state, point)
	if point.is_empty():
		bench.tools.put_away()
		return
	bench.tools.show_at(point["mount"], point["at"], point["axis"], delta)
	bench.stage.work(state.mount, state.index, delta)
	hand.pulse(0.18, 0.02)


## Un doigt nu enfonce les connecteurs, les loquets et les caches.
func _use_finger(hand: VrHand, delta: float) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	var point: Dictionary = _point_near(hand.finger(), FINGER_REACH, false) if hand.pose.valid else {}
	_switch_point(state, point)
	if not point.is_empty() and bench.stage.work(state.mount, state.index, delta):
		hand.pulse(0.9, 0.05)


func _switch_point(state: VrBenchHand, point: Dictionary) -> void:
	var mount_id: StringName = (point["mount"] as MountDef).id if not point.is_empty() else &""
	var index: int = int(point["index"]) if not point.is_empty() else -1
	if mount_id == state.mount and index == state.index:
		return
	if not state.mount.is_empty():
		bench.stage.stop_work(state.mount)
	state.mount = mount_id
	state.index = index
	if not point.is_empty():
		bench.controls.worked.emit(point["mount"])


func _turn(hand: VrHand) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	var angle: float = _angle_of(hand.pinch_point())
	bench.stage.turn(clampf(angle_difference(state.angle, angle), -0.3, 0.3))
	state.angle = angle


## On ouvre les doigts : la pièce s'enclenche, ou retourne sur le tapis.
func _finish(hand: VrHand) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	if state.job == Job.PART:
		var part: AssemblyPart = state.part
		if not state.snap.is_empty() and hand.pose.valid and bench.stage.place(part, state.snap):
			hand.pulse(1.0, 0.07)
		else:
			bench.stage.release(part)
	elif state.job == Job.TOOL:
		bench.tools.put_away()
	_finger_off(hand)
	state.clear()
	hand.busy = null
	# L'autre main tient peut-être encore une pièce : ses fantômes reviennent.
	var other: VrBenchHand = _jobs[1 - hand.side]
	if other.job == Job.PART:
		bench.stage.show_ghosts(other.part)
		bench.stage.heat_ghost(other.snap)


func _finger_off(hand: VrHand) -> void:
	_switch_point(_jobs[hand.side], {})


func _drop(hand: VrHand) -> void:
	var state: VrBenchHand = _jobs[hand.side]
	if hand.busy == self:
		hand.busy = null
	if state.job == Job.PART and is_instance_valid(state.stage) and is_instance_valid(state.part):
		state.stage.release(state.part)
	if state.job == Job.TOOL and is_instance_valid(bench):
		bench.tools.put_away()
	state.clear()
	state.mount = &""
	state.index = -1


# --- Recherche ----------------------------------------------------------------------------

## Pièce la plus proche des doigts, celles en vrac d'abord.
func part_near(at: Vector3) -> AssemblyPart:
	var best: AssemblyPart = null
	var nearest: float = GRAB_REACH
	for part: AssemblyPart in bench.stage.parts():
		if part.held or not part.is_visible_in_tree():
			continue
		var local: Vector3 = part.global_transform.affine_inverse() * at
		var box: AABB = part.bounds()
		var inside: Vector3 = local.clamp(box.position, box.end)
		var scale_: float = part.global_basis.get_scale().x
		# À égalité, on préfère ce qui traîne à ce qui est déjà monté, et le petit au gros.
		var gap: float = local.distance_to(inside) * scale_ + (0.02 if part.placed else 0.0) + box.get_longest_axis_size() * scale_ * 0.02
		if gap < nearest:
			nearest = gap
			best = part
	return best


## Pièce en vrac visée de loin : on la fait venir à soi.
func _part_aimed(hand: VrHand) -> AssemblyPart:
	var from: Vector3 = hand.aim_origin()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + hand.aim_direction() * FAR_REACH, AssemblyPart.LAYER)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	var part: AssemblyPart = AssemblyPart.of(hit["collider"] as Object) if not hit.is_empty() else null
	return part if part != null and not part.placed and not part.held else null


## Point à travailler le plus proche. `tool` : ceux qui demandent un outil.
func _point_near(at: Vector3, reach: float, tool: bool) -> Dictionary:
	var best: Dictionary = {}
	var nearest: float = reach
	for point: Dictionary in bench.stage.open_points():
		var mount: MountDef = point["mount"]
		if (mount.is_squeezed() or AssemblyStage.SCREW_VERBS.has(mount.verb)) != tool:
			continue
		var gap: float = (point["at"] as Vector3).distance_to(at)
		if gap < nearest:
			nearest = gap
			best = point
	return best


func _over_bench(hand: VrHand) -> bool:
	var local: Vector3 = bench.global_transform.affine_inverse() * hand.pinch_point()
	return absf(local.x) < 1.1 and absf(local.z) < 0.75 and local.y > AssemblyBench.TOP - 0.15 and local.y < AssemblyBench.TOP + 1.0


func _near_machine(at: Vector3) -> bool:
	return at.distance_to(bench.stage.to_global(bench.stage.focus())) < bench.stage.radius() + TURN_REACH


func _angle_of(at: Vector3) -> float:
	var arm: Vector3 = at - bench.stage.to_global(bench.stage.focus())
	return atan2(arm.x, arm.z)


## Distance à laquelle une pièce est « dans la main » sans avoir à y venir.
static func _reach_of(part: AssemblyPart) -> float:
	return part.bounds().get_longest_axis_size() * part.global_basis.get_scale().x * 0.6 + 0.04


## Une grosse pièce s'aimante de plus loin qu'une vis de carte mère.
static func _size_bonus(part: AssemblyPart) -> float:
	return minf(part.bounds().get_longest_axis_size() * part.global_basis.get_scale().x * 0.1, 0.04)


# --- Affichage ----------------------------------------------------------------------------

func _push_buttons() -> void:
	var order: WorkOrder = bench.stage.order
	power.enabled = not order.tested and order.can_test()
	send.enabled = order.tested and order.can_deliver()
	var fingers: Array[Vector3] = []
	for hand: VrHand in _rig.hands:
		if hand.is_free():
			fingers.append(hand.finger())
			fingers.append(hand.point(VrHandPose.PALM))
	for button: VrPushButton in [power, send]:
		if button.push(fingers):
			for hand: VrHand in _rig.hands:
				hand.pulse(0.8, 0.06)


## La liste à gauche, le conseil au-dessus, les autres boutons à droite, sur le
## mur du fond : l'établi reste dégagé.
func _show(working: bool) -> void:
	for button: VrPushButton in [power, send]:
		button.visible = working
	for screen: VrScreen in [steps, advice, buttons]:
		screen.visible = working
	if not working:
		return
	steps.show_region(bench.hud.steps_rect())
	advice.show_region(bench.hud.advice_rect())
	buttons.show_region(bench.hud.buttons_rect())
	var top: float = AssemblyBench.TOP
	steps.position = Vector3(-0.62, top + 0.2 + steps.size().y * 0.5, -0.3)
	steps.rotation = Vector3(-0.16, 0.35, 0.0)
	advice.position = Vector3(0.06, top + 0.5, -0.36)
	advice.rotation.x = -0.2
	buttons.position = Vector3(0.7, top + 0.32, -0.3)
	buttons.rotation = Vector3(-0.2, -0.4, 0.0)


func _screen(canvas: SubViewport) -> VrScreen:
	var screen: VrScreen = VrScreen.create(canvas, Rect2(0, 0, 100, 100), PANEL_PIXEL)
	screen.set_priority(8)
	screen.visible = false
	add_child(screen)
	return screen
