class_name BenchControls
extends Node
## Souris et doigt à l'établi : on attrape une pièce et on la glisse vers son
## fantôme, on maintient le clic sur une vis, on tourne autour de la machine
## en glissant dans le vide. Double-clic : la pièce se pose toute seule.

signal refused(reason: String)
signal picked(part: AssemblyPart)
## La pièce visée change (null : rien).
signal hovered(part: AssemblyPart)
signal worked(mount: MountDef)

enum Mode { IDLE, ORBIT, PAN, DRAG, WORK }

## Distance d'accroche à l'écran, en part de la hauteur de l'image.
const SNAP: float = 0.075
const POINT_REACH: float = 0.035
## Rapproche la pièce tenue de l'œil, pour qu'elle passe au-dessus du reste.
const LIFT: float = 0.12
const CLICK_SLOP: float = 7.0
const RAY_LENGTH: float = 6.0

var enabled: bool = false
var _stage: AssemblyStage
var _camera: BenchCamera
var _tools: BenchTools
var _mode: Mode = Mode.IDLE
var _cursor: Vector2
var _pressed_at: Vector2
var _held: AssemblyPart = null
var _snap: StringName = &""
var _home_depth: float = 1.0
var _work_mount: StringName = &""
var _work_index: int = -1
var _hover: AssemblyPart = null
var _fingers: Dictionary[int, Vector2] = {}


func _init() -> void:
	name = "Controls"


func bind(stage: AssemblyStage, camera: BenchCamera, tools: BenchTools) -> void:
	drop()
	_stage = stage
	_camera = camera
	_tools = tools
	_hover = null


func mode() -> Mode:
	return _mode


func held() -> AssemblyPart:
	return _held


func snapped_slot() -> StringName:
	return _snap


func work_progress() -> float:
	return _stage.work_progress(_work_mount, _work_index) if _mode == Mode.WORK else 0.0


func cursor() -> Vector2:
	return _cursor


## Lâche tout (fermeture de l'établi).
func drop() -> void:
	if _held != null and is_instance_valid(_held):
		_stage.release(_held)
	_held = null
	_snap = &""
	_stop_work()
	_mode = Mode.IDLE
	_fingers.clear()


## Événements qui n'ont pas touché un bouton. Vrai si l'établi s'en est servi.
func handle(event: InputEvent) -> bool:
	if not enabled or _stage == null:
		return false
	if _pinch(event):
		return true
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_cursor = motion.position
		if _fingers.size() < 2:
			if _mode == Mode.ORBIT:
				_camera.orbit(motion.relative)
			elif _mode == Mode.PAN:
				_camera.pan(motion.relative)
		return true
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null:
		return false
	_cursor = click.position
	match click.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if click.pressed:
				_camera.zoom(0.88, click.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if click.pressed:
				_camera.zoom(1.0 / 0.88, click.position)
		MOUSE_BUTTON_LEFT:
			if click.pressed:
				press(click.position, click.double_click)
			else:
				release()
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			_side_button(click)
		_:
			return false
	return true


func press(screen: Vector2, twice: bool = false) -> void:
	_cursor = screen
	_pressed_at = screen
	if _start_work(screen):
		return
	var part: AssemblyPart = part_at(screen)
	if part == null or part.placed:
		_mode = Mode.ORBIT
		return
	if twice:
		_auto_place(part)
		return
	grab(part)


## Prend une pièce en vrac.
func grab(part: AssemblyPart) -> void:
	_held = part
	_mode = Mode.DRAG
	_home_depth = _depth(part.center())
	_stage.hold(part)
	picked.emit(part)
	if _stage.open_slots(part).is_empty():
		refused.emit(_stage.order.blocker(part.mount_id))


func release() -> void:
	match _mode:
		Mode.DRAG:
			var part: AssemblyPart = _held
			_held = null
			if _snap.is_empty() or not _stage.place(part, _snap):
				_stage.release(part)
			_snap = &""
		Mode.WORK:
			_stage.stop_work(_work_mount)
			_stop_work()
	_mode = Mode.IDLE


## Pièce sous le curseur, ou null.
func part_at(screen: Vector2) -> AssemblyPart:
	var from: Vector3 = _camera.project_ray_origin(screen)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from,
			from + _camera.project_ray_normal(screen) * RAY_LENGTH, AssemblyPart.LAYER)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit: Dictionary = _camera.get_world_3d().direct_space_state.intersect_ray(query)
	return AssemblyPart.of(hit["collider"] as Object) if not hit.is_empty() else null


## Point à travailler le plus proche du curseur, ou {}.
func point_at(screen: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var nearest: float = POINT_REACH * _view_height()
	for point: Dictionary in _stage.open_points():
		var at: Vector3 = point["at"]
		if _camera.is_position_behind(at):
			continue
		var gap: float = _camera.unproject_position(at).distance_to(screen)
		if gap < nearest:
			nearest = gap
			best = point
	return best


func advance(delta: float) -> void:
	if not enabled or _stage == null:
		return
	match _mode:
		Mode.DRAG:
			_drag(delta)
		Mode.WORK:
			_work(delta)
		Mode.IDLE:
			_set_hover(part_at(_cursor))


# --- Interne -------------------------------------------------------------------

func _side_button(click: InputEventMouseButton) -> void:
	if click.pressed and _mode == Mode.IDLE:
		_pressed_at = click.position
		_mode = Mode.PAN
	elif not click.pressed and _mode == Mode.PAN:
		_mode = Mode.IDLE
		if click.button_index == MOUSE_BUTTON_RIGHT and click.position.distance_to(_pressed_at) < CLICK_SLOP:
			var part: AssemblyPart = part_at(click.position)
			if part != null and part.placed:
				_stage.take_out(part.mount_id)


func _auto_place(part: AssemblyPart) -> void:
	var slots: Array[StringName] = _stage.open_slots(part)
	if slots.is_empty():
		refused.emit(_stage.order.blocker(part.mount_id))
	else:
		_stage.place(part, slots[0])


func _start_work(screen: Vector2) -> bool:
	var point: Dictionary = point_at(screen)
	if point.is_empty():
		return false
	_work_mount = (point["mount"] as MountDef).id
	_work_index = point["index"]
	_mode = Mode.WORK
	worked.emit(point["mount"])
	return true


func _work(delta: float) -> void:
	for point: Dictionary in _stage.open_points():
		if (point["mount"] as MountDef).id == _work_mount and int(point["index"]) == _work_index:
			_tools.show_at(point["mount"], point["at"], point["axis"], delta)
			_stage.work(_work_mount, _work_index, delta)
			return
	# Vis finie, bouton toujours enfoncé : on passe à celle sous le curseur.
	_tools.put_away()
	_start_work(_cursor)


func _stop_work() -> void:
	_work_mount = &""
	_work_index = -1
	if _tools != null:
		_tools.put_away()


func _drag(delta: float) -> void:
	var snap: StringName = &""
	var nearest: float = INF
	for mount_id: StringName in _stage.open_slots(_held):
		var gap: float = _camera.unproject_position(_stage.slot_center(mount_id)).distance_to(_cursor) / _view_height()
		if gap < nearest:
			nearest = gap
			snap = mount_id
	var near: float = clampf(1.0 - nearest / 0.45, 0.0, 1.0) if not snap.is_empty() else 0.0
	var wanted: Transform3D = _held.global_transform
	if near > 0.0:
		wanted.basis = AssemblyPart.blend(Transform3D((_stage.global_transform * _held.home).basis, Vector3.ZERO),
				Transform3D(_stage.slot(snap).global_basis, Vector3.ZERO), smoothstep(0.0, 0.75, near)).basis
	else:
		wanted.basis = (_stage.global_transform * _held.home).basis
	var depth: float = _home_depth
	if not snap.is_empty():
		depth = lerpf(_home_depth, _depth(_stage.slot_center(snap)), near)
	var center: Vector3 = _camera.project_position(_cursor, maxf(depth - LIFT, 0.1))
	if nearest < SNAP:
		# Juste au-dessus de sa place : il n'y a plus qu'à lâcher.
		center = _stage.slot_center(snap) + (_camera.global_position - _stage.slot_center(snap)).normalized() * 0.02
	else:
		snap = &""
	if snap != _snap:
		_snap = snap
		_stage.heat_ghost(snap)
	wanted.origin = center - wanted.basis * _held.bounds().get_center()
	_held.global_transform = AssemblyPart.blend(_held.global_transform, wanted, 1.0 - exp(-22.0 * delta))


func _set_hover(part: AssemblyPart) -> void:
	if part != _hover or (part == null and _hover != null):
		_hover = part
		hovered.emit(part)


## Deux doigts : zoom en pinçant, déplacement en glissant.
func _pinch(event: InputEvent) -> bool:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_fingers[touch.index] = touch.position
			if _fingers.size() == 2:
				release()
		else:
			_fingers.erase(touch.index)
		return _fingers.size() >= 2
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag == null or not _fingers.has(drag.index):
		return false
	if _fingers.size() == 2:
		var others: Array[int] = _fingers.keys()
		others.erase(drag.index)
		var other: Vector2 = _fingers[others[0]]
		var before: float = maxf(_fingers[drag.index].distance_to(other), 1.0)
		_camera.zoom(clampf(before / maxf(drag.position.distance_to(other), 1.0), 0.7, 1.4), (drag.position + other) * 0.5)
		_camera.pan(drag.relative * 0.5)
	_fingers[drag.index] = drag.position
	return _fingers.size() >= 2


func _depth(point: Vector3) -> float:
	return -(_camera.global_transform.affine_inverse() * point).z


func _view_height() -> float:
	return maxf(_camera.get_viewport().get_visible_rect().size.y, 1.0)
