class_name AssemblyStage
extends Node3D
## Le montage en 3D : la machine au milieu du tapis, les pièces en vrac
## autour, les fantômes qui montrent où poser, les vis à serrer. Ne sait rien
## de la souris ni des mains : `BenchControls` (écran) et les mains en VR
## appellent les mêmes méthodes.

signal part_placed(mount: MountDef)
signal part_removed(mount: MountDef)
signal point_done(mount: MountDef)
## Tout ce qui change l'avancement (pour l'affichage).
signal advanced

## Plateau disponible (x, z) autour du milieu du tapis.
const BENCH_HALF: Vector2 = Vector2(0.93, 0.36)
const CLEARANCE: float = 0.035
## Secondes pour serrer une vis, pour remplir la seringue.
const FASTEN_SECONDS: float = 0.55
const SQUEEZE_SECONDS: float = 2.4
const GHOST: Color = Color(0.25, 0.85, 1.0, 0.3)
const GHOST_HOT: Color = Color(0.4, 1.0, 0.6, 0.55)
const MARKER: Color = Color(1.0, 0.78, 0.2)
const SCREW_VERBS: PackedStringArray = ["Visser", "Serrer", "Serrer l'écrou"]

var order: WorkOrder
var _tint: Color = Color.WHITE
## Plateau tournant sous la machine : on peut la présenter sous un autre angle.
var _pivot: Node3D = Node3D.new()
var _frame: Node3D
var _slots: Dictionary[StringName, Node3D] = {}
var _parts: Array[AssemblyPart] = []
var _loose: Node3D
## Pièces qui attendent qu'une place se libère sur le tapis.
var _waiting: Array[AssemblyPart] = []
var _ghosts: Dictionary[StringName, Node3D] = {}
var _markers: Dictionary[String, Node3D] = {}
var _screws: Dictionary[String, Node3D] = {}
## Avancement du point en cours de serrage.
var _turning: Dictionary[String, float] = {}
var _clock: float = 0.0
var _powered: bool = false

static var _ghost_material: Dictionary[Color, StandardMaterial3D] = {}


func _init() -> void:
	name = "AssemblyStage"


func setup(work: WorkOrder, tint: Color = Color.WHITE) -> void:
	order = work
	_tint = tint
	_frame = Node3D.new()
	_frame.name = "Frame"
	_frame.transform = order.plan.frame
	_pivot.name = "Pivot"
	add_child(_pivot)
	_pivot.add_child(_frame)
	_loose = Node3D.new()
	_loose.name = "Loose"
	add_child(_loose)
	var base: Node3D = PartModel.create(order.base_model(), tint)
	base.name = "Base"
	base.position = order.plan.base_position
	_frame.add_child(base)
	if not order.plan.stand_model.is_empty():
		var stand: Node3D = PartModel.create(order.plan.stand_model)
		stand.name = "Stand"
		stand.position = order.plan.stand_position
		stand.scale = Vector3.ONE * order.plan.stand_scale
		_frame.add_child(stand)
	for mount: MountDef in order.mounts():
		var slot: Node3D = Node3D.new()
		slot.name = "Slot_%s" % mount.id
		slot.transform = mount.transform()
		(_slots[mount.parent] if not mount.parent.is_empty() else _frame).add_child(slot)
		_slots[mount.id] = slot
		var part: AssemblyPart = AssemblyPart.new()
		part.setup(mount.id, order.model_of(mount, order.is_placed(mount.id)), tint)
		_parts.append(part)
		if order.is_placed(mount.id):
			slot.add_child(part)
			part.placed = true
			_refresh_squeeze(mount)
		else:
			_loose.add_child(part)
			_waiting.append(part)
	_arrange(false)
	_refresh_points()


# --- Lecture ------------------------------------------------------------------

func parts() -> Array[AssemblyPart]:
	return _parts


func part_of(mount_id: StringName) -> AssemblyPart:
	for part: AssemblyPart in _parts:
		if part.mount_id == mount_id:
			return part
	return null


func slot(mount_id: StringName) -> Node3D:
	return _slots.get(mount_id)


## Milieu de la pièce une fois en place (repère du monde).
func slot_center(mount_id: StringName) -> Vector3:
	return _slots[mount_id].global_transform * PartModel.bounds(order.model_of(order.mount(mount_id), true)).get_center()


## Emplacements où cette pièce peut aller tout de suite : le sien et ceux de ses jumelles.
func open_slots(part: AssemblyPart) -> Array[StringName]:
	var result: Array[StringName] = []
	for mount: MountDef in order.mounts():
		if order.model_of(mount) == part.model and _same_job(mount, order.mount(part.mount_id)) and order.blocker(mount.id).is_empty():
			result.append(mount.id)
	return result


## Milieu de la machine et rayon qui l'englobe, pour cadrer la caméra.
func focus() -> Vector3:
	return _machine_box().get_center()


func radius() -> float:
	return _machine_box().size.length() * 0.5


## Points à travailler en ce moment : clé, emplacement, rang, position (monde), axe sortant.
func open_points() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for mount: MountDef in order.mounts():
		if not order.is_placed(mount.id):
			continue
		for i: int in mount.points.size():
			if not order.point_done(mount.id, i):
				result.append({"key": _key(mount.id, i), "mount": mount, "index": i,
						"at": _slots[mount.id].global_transform * mount.points[i], "axis": _axis(mount, i)})
	return result


# --- Gestes ---------------------------------------------------------------------

## Une main (ou la souris) prend la pièce ; elle la déplace ensuite elle-même.
func hold(part: AssemblyPart) -> void:
	part.held = true
	part.stop()
	show_ghosts(part)


## Pose la pièce dans `mount_id` (échange avec sa jumelle si besoin).
func place(part: AssemblyPart, mount_id: StringName) -> bool:
	if not order.place(mount_id):
		return false
	if part.mount_id != mount_id:
		var twin: AssemblyPart = part_of(mount_id)
		twin.mount_id = part.mount_id
		part.mount_id = mount_id
	part.held = false
	part.placed = true
	var mount: MountDef = order.mount(mount_id)
	part.reparent(_slots[mount_id])
	part.show_model(order.model_of(mount, true), _tint)
	part.glide(Transform3D.IDENTITY, 0.0 if mount.is_squeezed() else 0.16)
	_refresh_squeeze(mount)
	hide_ghosts()
	_refresh_points()
	_arrange(true)
	part_placed.emit(mount)
	advanced.emit()
	return true


## Repose la pièce à sa place sur le tapis.
func release(part: AssemblyPart) -> void:
	part.held = false
	hide_ghosts()
	if part.get_parent() != _loose:
		part.reparent(_loose)
	part.glide(part.home)


## Démonte une pièce posée (et ce qui repose dessus).
func take_out(mount_id: StringName) -> void:
	_bring_back(order.remove(mount_id))
	advanced.emit()


## Fait avancer un point pendant `delta` secondes. Vrai quand il est fini.
func work(mount_id: StringName, index: int, delta: float) -> bool:
	var mount: MountDef = order.mount(mount_id)
	if mount == null or not order.is_placed(mount_id) or order.point_done(mount_id, index):
		return false
	if mount.is_squeezed():
		order.squeeze(mount_id, delta / SQUEEZE_SECONDS)
		_refresh_squeeze(mount)
		if order.is_done(mount_id):
			_finish_point(mount)
			return true
		return false
	var key: String = _key(mount_id, index)
	_turning[key] = _turning.get(key, 0.0) + delta / FASTEN_SECONDS
	_turn_screw(key, _turning[key])
	if _turning[key] < 1.0:
		return false
	_turning.erase(key)
	order.fasten(mount_id, index)
	_finish_point(mount)
	return true


## On relâche la seringue : la dose est ce qu'elle est.
func stop_work(mount_id: StringName) -> void:
	var mount: MountDef = order.mount(mount_id)
	if mount != null and mount.is_squeezed() and order.is_placed(mount_id) and not order.is_done(mount_id):
		order.squeeze(mount_id, 0.0, true)
		if order.is_done(mount_id):
			_finish_point(mount)


func work_progress(mount_id: StringName, index: int) -> float:
	var mount: MountDef = order.mount(mount_id)
	return order.amount(mount_id) if mount != null and mount.is_squeezed() else _turning.get(_key(mount_id, index), 0.0)


## Après un essai : les pièces fautives reviennent sur le tapis.
func apply_test(report: TestReport) -> void:
	_bring_back(report.returned)
	_powered = report.passed()
	_refresh_points()
	_arrange(true)
	advanced.emit()


## Ventilateurs, hélices et voyants quand la machine tourne.
func set_powered(on: bool) -> void:
	_powered = on


func is_powered() -> bool:
	return _powered


## Fait tourner la machine sur elle-même. Les pièces en vrac ne bougent pas.
func turn(angle: float) -> void:
	var middle: Vector3 = focus()
	middle.y = 0.0
	var turned: Transform3D = Transform3D(Basis(Vector3.UP, _pivot.rotation.y + angle), Vector3.ZERO)
	turned.origin = middle - turned.basis * middle
	_pivot.transform = turned
	for point: Dictionary in open_points():
		var marker: Node3D = _markers.get(point["key"])
		if marker != null:
			marker.global_transform = _facing(point["at"], point["axis"], marker.scale.x)


# --- Fantômes -------------------------------------------------------------------

func show_ghosts(part: AssemblyPart) -> void:
	hide_ghosts()
	for mount_id: StringName in open_slots(part):
		var ghost: Node3D = PartModel.create(order.model_of(order.mount(mount_id)), _tint)
		ghost.name = "Ghost"
		_slots[mount_id].add_child(ghost)
		_ghosts[mount_id] = ghost
	heat_ghost(&"")


## Met en vert le fantôme prêt à recevoir la pièce.
func heat_ghost(mount_id: StringName) -> void:
	for id: StringName in _ghosts:
		var material: StandardMaterial3D = _ghost(GHOST_HOT if id == mount_id else GHOST)
		for mesh: Node in _ghosts[id].get_children():
			(mesh as MeshInstance3D).material_override = material


func hide_ghosts() -> void:
	for id: StringName in _ghosts:
		_ghosts[id].queue_free()
	_ghosts.clear()


static func _ghost(color: Color) -> StandardMaterial3D:
	if not _ghost_material.has(color):
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.no_depth_test = true
		material.render_priority = 2
		_ghost_material[color] = material
	return _ghost_material[color]


# --- Interne ----------------------------------------------------------------------

func _process(delta: float) -> void:
	_clock += delta
	var pulse: float = 1.0 + 0.22 * sin(_clock * 6.0)
	for key: String in _markers:
		_markers[key].scale = Vector3.ONE * pulse
	if _powered:
		for part: AssemblyPart in _parts:
			if part.placed and _spins(part.model):
				part.rotate_object_local(Vector3.UP, delta * 26.0)


## Ce qui tourne quand la machine est sous tension (un module débrochable, non).
static func _spins(model: String) -> bool:
	return model.ends_with("drone_prop") or model.ends_with("parts/fan") or model.ends_with("parts/fan_rgb")

func _finish_point(mount: MountDef) -> void:
	_refresh_points()
	_arrange(true)
	point_done.emit(mount)
	advanced.emit()


func _bring_back(ids: Array[StringName]) -> void:
	for mount_id: StringName in ids:
		var part: AssemblyPart = part_of(mount_id)
		part.placed = false
		part.scale = Vector3.ONE
		part.show_model(order.model_of(order.mount(mount_id)), _tint)
		part.reparent(_loose)
		if not _waiting.has(part):
			_waiting.append(part)
	_refresh_points()
	_arrange(true)


## Range toutes les pièces en vrac ; celles qu'on peut poser passent devant.
func _arrange(smooth: bool) -> void:
	var box: AABB = _machine_box(true)
	var left: float = minf(box.position.x - CLEARANCE, BENCH_HALF.x)
	var right: float = maxf(box.end.x + CLEARANCE, -BENCH_HALF.x)
	var tray: TrayLayout = TrayLayout.new([
		Rect2(right, -BENCH_HALF.y, BENCH_HALF.x - right, BENCH_HALF.y * 2.0),
		Rect2(-BENCH_HALF.x, -BENCH_HALF.y, left + BENCH_HALF.x, BENCH_HALF.y * 2.0),
	])
	var loose: Array[AssemblyPart] = []
	for part: AssemblyPart in _parts:
		if not part.placed:
			loose.append(part)
	_waiting.clear()
	for part: AssemblyPart in loose:
		var mount: MountDef = order.mount(part.mount_id)
		var scale_to_bench: float = _slots[mount.id].global_basis.get_scale().x / maxf(global_basis.get_scale().x, 0.001)
		var turn: Basis = MountDef.basis_of(mount.lay).scaled(Vector3.ONE * scale_to_bench)
		var lying: AABB = Transform3D(turn, Vector3.ZERO) * part.bounds()
		# Une pièce longue se couche dans le sens de la largeur du tapis.
		if lying.size.z > lying.size.x * 1.6 and lying.size.z > 0.2:
			turn = Basis(Vector3.UP, PI * 0.5) * turn
			lying = Transform3D(turn, Vector3.ZERO) * part.bounds()
		var corner: Vector2 = tray.take(Vector2(maxf(lying.size.x, AssemblyPart.MIN_GRAB), maxf(lying.size.z, AssemblyPart.MIN_GRAB)))
		part.visible = corner != Vector2.INF or part.held
		if corner == Vector2.INF:
			_waiting.append(part)
			continue
		part.home = Transform3D(turn, Vector3(corner.x - lying.position.x, -lying.position.y, corner.y - lying.position.z))
		if not part.held:
			part.glide(part.home, 0.3 if smooth else 0.0)


## Boîte de la machine dans le repère de l'établi. `whole` : une fois finie.
func _machine_box(whole: bool = false) -> AABB:
	var box: AABB = _frame.transform * (Transform3D(Basis.IDENTITY, order.plan.base_position) * PartModel.bounds(order.base_model()))
	for mount: MountDef in order.mounts():
		if (whole and mount.gpu_index == 0) or order.is_placed(mount.id):
			box = box.merge(_to_stage(_slots[mount.id]) * PartModel.bounds(order.model_of(mount, true)))
	return box


func _to_stage(node: Node3D) -> Transform3D:
	var result: Transform3D = node.transform
	var parent: Node3D = node.get_parent() as Node3D
	while parent != null and parent != _pivot:
		result = parent.transform * result
		parent = parent.get_parent() as Node3D
	return result


func _refresh_squeeze(mount: MountDef) -> void:
	if mount.is_squeezed() and order.is_placed(mount.id):
		var grown: float = 0.15 + 1.6 * order.amount(mount.id)
		part_of(mount.id).scale = Vector3(grown, 0.5 + order.amount(mount.id), grown)


func _refresh_points() -> void:
	var wanted: Dictionary[String, bool] = {}
	for point: Dictionary in open_points():
		var key: String = point["key"]
		wanted[key] = true
		if not _markers.has(key):
			_add_marker(key, point)
	for key: String in _markers.keys():
		if not wanted.has(key):
			_markers[key].queue_free()
			_markers.erase(key)
	for key: String in _screws.keys():
		var mount_id: StringName = StringName(key.get_slice("/", 0))
		if not order.is_placed(mount_id):
			_screws[key].queue_free()
			_screws.erase(key)


func _add_marker(key: String, point: Dictionary) -> void:
	var mount: MountDef = point["mount"]
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.0075
	torus.outer_radius = 0.0105
	torus.rings = 20
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = _ghost(MARKER)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_transform = _facing(point["at"], point["axis"], 1.0)
	_markers[key] = ring
	if SCREW_VERBS.has(mount.verb):
		var screw: Node3D = PartModel.create("workshop/screw")
		_slots[mount.id].add_child(screw)
		screw.global_transform = _facing(point["at"] + (point["axis"] as Vector3) * 0.012, point["axis"], 1.0)
		screw.set_meta(&"start", screw.position)
		screw.set_meta(&"down", screw.get_parent_node_3d().global_basis.inverse() * (-(point["axis"] as Vector3) * 0.012))
		_screws[key] = screw


func _turn_screw(key: String, t: float) -> void:
	var screw: Node3D = _screws.get(key)
	if screw != null:
		screw.position = (screw.get_meta(&"start") as Vector3) + (screw.get_meta(&"down") as Vector3) * clampf(t, 0.0, 1.0)
		screw.rotate_object_local(Vector3.UP, -0.55)


## Repère dont +y suit l'axe (monde).
static func _facing(at: Vector3, axis: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP, axis) if axis.dot(Vector3.UP) > -0.999 else Quaternion(Vector3.RIGHT, PI)).scaled(Vector3.ONE * size), at)


## Vers l'extérieur de la pièce : la face de sa boîte la plus proche du point.
func _axis(mount: MountDef, index: int) -> Vector3:
	var box: AABB = PartModel.bounds(order.model_of(mount, true))
	var point: Vector3 = mount.points[index]
	var best: Vector3 = Vector3.UP
	var nearest: float = INF
	for axis: int in 3:
		for side: int in [-1, 1]:
			var face: float = box.end[axis] if side > 0 else box.position[axis]
			var gap: float = absf(face - point[axis])
			if gap < nearest - 0.0005:
				nearest = gap
				best = Vector3.ZERO
				best[axis] = side
	return (_slots[mount.id].global_basis * best).normalized()


static func _same_job(a: MountDef, b: MountDef) -> bool:
	return a.id == b.id or (a.kind == b.kind and a.points == b.points and a.verb == b.verb and a.rotation == b.rotation)


static func _key(mount_id: StringName, index: int) -> String:
	return "%s/%d" % [mount_id, index]
