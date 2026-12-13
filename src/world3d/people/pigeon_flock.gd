class_name PigeonFlock
extends Node3D
## Pigeons de la rue (les décors « pigeon » de street.json) : ils picorent en
## sautillant, s'envolent tous ensemble quand le joueur approche, puis
## reviennent se poser un peu plus tard. L'un d'eux peut emporter le kebab
## qu'on vient d'acheter (carry_snack). Enfant de la rue : tout est dans son
## repère.

signal scattered

enum Stage { PECK, FLY, AWAY }

const PROP: StringName = &"pigeon"
## Le joueur effraie les pigeons à moins de cette distance (à plat).
const SCARE_DISTANCE: float = 2.6
## Un envol emporte tous les pigeons à moins de cette distance du premier.
const FLOCK_RADIUS: float = 7.0
const FLY_TIME: float = 3.0
const FLY_SPEED: Vector2 = Vector2(4.0, 3.2)
const RETURN_TIME: Vector2 = Vector2(18.0, 30.0)
const HOP_HEIGHT: float = 0.06
const SNACK_SIZE: Vector3 = Vector3(0.14, 0.08, 0.08)
const SNACK_COLOR: Color = Color(0.85, 0.62, 0.3)


class Pigeon:
	var node: Node3D
	var home: Vector3
	var home_yaw: float
	var stage: Stage = Stage.PECK
	var timer: float = 0.0
	var velocity: Vector3 = Vector3.ZERO
	var phase: float = 0.0


var _pigeons: Array[Pigeon] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Les pigeons parmi les décors de la rue : ils vivent ici, pas en décor fixe.
static func take_pigeons(placements: Array[Placement]) -> Array[Placement]:
	return placements.filter(func(placement: Placement) -> bool: return placement.prop_id == PROP)


## Les décors de la rue sans les pigeons.
static func without_pigeons(placements: Array[Placement]) -> Array[Placement]:
	return placements.filter(func(placement: Placement) -> bool: return placement.prop_id != PROP)


func setup(birds: Array[Placement], props: PropCatalog, seed_value: int = -1) -> void:
	name = "Pigeons"
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	var prop: PropDef = props.find(PROP)
	if prop == null:
		return
	for placement: Placement in birds:
		for at: Vector3 in placement.positions():
			var pigeon: Pigeon = Pigeon.new()
			pigeon.node = PropBuilder.build(prop, placement.tint, false)
			pigeon.home = at
			pigeon.home_yaw = deg_to_rad(placement.rotation_y)
			pigeon.phase = _rng.randf() * TAU
			pigeon.node.position = at
			pigeon.node.rotation.y = pigeon.home_yaw
			add_child(pigeon.node, true)
			_pigeons.append(pigeon)


func pigeons() -> Array[Pigeon]:
	return _pigeons


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var player: Vector3 = to_local(camera.global_position) if camera != null else Vector3(INF, 0, INF)
	advance(delta, player)


## Avance de `delta` secondes ; `player` est la position du joueur dans le
## repère de la rue.
func advance(delta: float, player: Vector3) -> void:
	for pigeon: Pigeon in _pigeons:
		if pigeon.stage == Stage.PECK and _flat_distance(pigeon.home, player) < SCARE_DISTANCE:
			scatter(pigeon.home, player)
			break
	for pigeon: Pigeon in _pigeons:
		_step(pigeon, delta)


## Fait s'envoler les pigeons autour de `center`, loin de `away_from`.
func scatter(center: Vector3, away_from: Vector3) -> void:
	var flew: bool = false
	for pigeon: Pigeon in _pigeons:
		if pigeon.stage != Stage.PECK or _flat_distance(pigeon.home, center) > FLOCK_RADIUS:
			continue
		var away: Vector3 = Vector3(pigeon.home.x - away_from.x, 0.0, pigeon.home.z - away_from.z)
		if away.length_squared() < 0.01:
			away = Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1))
		away = away.normalized().rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		pigeon.velocity = away * FLY_SPEED.x + Vector3(0, FLY_SPEED.y, 0)
		pigeon.stage = Stage.FLY
		pigeon.timer = FLY_TIME
		pigeon.node.rotation.y = atan2(away.x, away.z)
		flew = true
	if flew:
		SoundLibrary.play_at(self, &"wings", center + Vector3(0, 0.5, 0), -3.0, 25.0)
		scattered.emit()


## Un pigeon en vol emporte le kebab du joueur. Vrai si l'un d'eux l'a pris.
func carry_snack() -> bool:
	for pigeon: Pigeon in _pigeons:
		if pigeon.stage == Stage.FLY and pigeon.node.get_node_or_null("Snack") == null:
			var snack: MeshInstance3D = SceneKit.block(pigeon.node, SNACK_SIZE, Vector3(0, 0.02, 0.12), SNACK_COLOR,
					false)
			snack.name = "Snack"
			return true
	return false


func _step(pigeon: Pigeon, delta: float) -> void:
	pigeon.timer -= delta
	match pigeon.stage:
		Stage.PECK:
			# Petits sauts sur place, la tête qui picore.
			pigeon.phase += delta * 6.0
			pigeon.node.position.y = pigeon.home.y + maxf(0.0, sin(pigeon.phase)) * HOP_HEIGHT
		Stage.FLY:
			pigeon.node.position += pigeon.velocity * delta
			if pigeon.timer <= 0.0:
				pigeon.stage = Stage.AWAY
				pigeon.timer = _rng.randf_range(RETURN_TIME.x, RETURN_TIME.y)
				pigeon.node.visible = false
		Stage.AWAY:
			if pigeon.timer <= 0.0:
				_land(pigeon)


func _land(pigeon: Pigeon) -> void:
	pigeon.stage = Stage.PECK
	pigeon.node.position = pigeon.home
	pigeon.node.rotation.y = pigeon.home_yaw
	pigeon.node.visible = true
	var snack: Node = pigeon.node.get_node_or_null("Snack")
	if snack != null:
		snack.queue_free()


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
