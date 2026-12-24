class_name BenchCamera
extends Camera3D
## Caméra de l'établi : elle tourne autour de la machine, s'approche du
## curseur quand on zoome, et part de la tête du joueur en douceur.

const FOV: float = 50.0
const MIN_DISTANCE: float = 0.22
const MAX_DISTANCE: float = 1.9
const PITCH_RANGE: Vector2 = Vector2(8.0, 86.0)
const TURN_SPEED: float = 0.32
const SMOOTH: float = 14.0
const ARRIVAL: float = 0.55
## Au plus près du plafond du garage.
const MAX_HEIGHT: float = 2.8

var _target: Vector3
var _yaw: float = 0.0
var _pitch: float = 50.0
var _distance: float = 1.3
var _rest: Vector3
var _rest_distance: float = 1.3
var _shown: Transform3D
var _arrival: float = 1.0
var _from: Transform3D


func _init() -> void:
	name = "BenchCamera"
	fov = FOV
	near = 0.02
	top_level = true


## Cadre la machine : `focus` est son milieu (monde), `size` son rayon.
func frame(focus: Vector3, size: float, from: Transform3D) -> void:
	_rest = focus
	_rest_distance = clampf(1.2 + size * 0.45, MIN_DISTANCE, MAX_DISTANCE)
	reset()
	_from = from
	_arrival = 0.0
	_shown = _wanted()
	global_transform = from


func reset() -> void:
	_target = _rest
	_distance = _rest_distance
	_yaw = 0.0
	_pitch = 50.0


## Tourne d'un déplacement en pixels.
func orbit(relative: Vector2) -> void:
	_yaw = wrapf(_yaw - relative.x * TURN_SPEED, -180.0, 180.0)
	_pitch = clampf(_pitch + relative.y * TURN_SPEED, PITCH_RANGE.x, PITCH_RANGE.y)


func pan(relative: Vector2) -> void:
	var scale_to_world: float = _distance * 0.0014
	_target += (-global_basis.x * relative.x + global_basis.y * relative.y) * scale_to_world
	_target = _rest + (_target - _rest).limit_length(1.0)


## `factor` < 1 : on s'approche, en visant ce qui est sous le curseur.
func zoom(factor: float, screen: Vector2) -> void:
	var before: float = _distance
	_distance = clampf(_distance * factor, MIN_DISTANCE, MAX_DISTANCE)
	if _distance < before:
		var under: Vector3 = project_position(screen, before)
		_target = _rest + (_target.lerp(under, 1.0 - _distance / before) - _rest).limit_length(1.0)
	elif _rest_distance > MIN_DISTANCE:
		_target = _target.lerp(_rest, clampf((_distance - before) / maxf(_rest_distance - before, 0.05), 0.0, 1.0))


func advance(delta: float) -> void:
	_shown = AssemblyPart.blend(_shown, _wanted(), 1.0 - exp(-SMOOTH * delta))
	if _arrival < 1.0:
		_arrival = minf(1.0, _arrival + delta / ARRIVAL)
		global_transform = AssemblyPart.blend(_from, _shown, smoothstep(0.0, 1.0, _arrival))
	else:
		global_transform = _shown


func _wanted() -> Transform3D:
	var direction: Vector3 = Basis.from_euler(Vector3(deg_to_rad(-_pitch), deg_to_rad(_yaw), 0.0)) * Vector3.BACK
	var at: Vector3 = _target + direction * _distance
	at.y = minf(at.y, MAX_HEIGHT)
	var up: Vector3 = Vector3.UP
	return Transform3D(Basis.IDENTITY, at).looking_at(_target, up)
