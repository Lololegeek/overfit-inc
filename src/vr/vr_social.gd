class_name VrSocial
extends Node
## Ce que les mains du joueur font aux gens : un signe ou un coucou s'adresse à
## celui qu'il regarde ; un doigt, une paume ou un poing qui le touche aussi, et
## un geste trop vif compte comme une gifle. Les voisins commentent. Les
## réponses sont dans `Reactive` et data/reactions.json.

## Portée d'un signe à pied et au volant (mètres), et cône du regard (cosinus).
const SIGHT: float = 9.0
const SIGHT_DRIVING: float = 16.0
const LOOK: float = 0.86
## Entre deux personnes, un mètre de plus vaut un peu d'écart du regard.
const FAR_COST: float = 0.012
const NEAR: float = 2.0
const NEAR_REFRESH: float = 0.2
const SLAP_SPEED: float = 1.9
const TOUCH_REACH: float = 0.015
const LET_GO_REACH: float = 0.06
## Un même contact ne compte qu'une fois, même si la main tremble au bord.
const LET_GO_TIME: float = 0.3
const WITNESS_REACH: float = 5.0
const WITNESS_DELAY: float = 0.9
const SHOCKING: Array[StringName] = [&"finger", &"slap"]
const WALLS: int = 1
## Une vitrine ou un comptoir juste devant quelqu'un ne le cache pas.
const COVER: float = 0.9

var _rig: VrRig
var _signs: Array[VrHandSign] = [VrHandSign.new(), VrHandSign.new()]
var _waves: Array[VrWave] = [VrWave.new(), VrWave.new()]
var _touched: Array[Reactive] = [null, null]
var _left_for: Array[float] = [0.0, 0.0]
var _near: Array[Reactive] = []
var _refresh: float = 0.0


func setup(rig: VrRig) -> void:
	name = "Social"
	_rig = rig


## `walking` : à pied, on peut toucher les gens. Au volant, on ne fait que des signes.
func advance(walking: bool, driving: bool, delta: float) -> void:
	if not walking and not driving:
		_touched = [null, null]
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = NEAR_REFRESH
		_near = _around(_rig.head.global_position, NEAR if walking else 0.0)
	for hand: VrHand in _rig.hands:
		_read_signs(hand, driving, delta)
		if walking:
			_touch(hand, delta)


## Celui à qui s'adresse un signe : le plus proche du centre du regard, qu'aucun
## mur ne cache.
func seen(reach: float, through: bool = false) -> Reactive:
	var eyes: Transform3D = _rig.head.global_transform
	var best: Reactive = null
	var best_score: float = -INF
	for someone: Reactive in _around(eyes.origin, reach):
		var gap: Vector3 = someone.head_point() - eyes.origin
		var look: float = gap.normalized().dot(-eyes.basis.z)
		var score: float = look - gap.length() * FAR_COST
		if look > LOOK and score > best_score and (through or _in_sight(eyes.origin, someone.head_point())):
			best = someone
			best_score = score
	return best


func _read_signs(hand: VrHand, driving: bool, delta: float) -> void:
	var free: bool = hand.pose.valid and (hand.busy == null or driving)
	var kind: StringName = _signs[hand.side].update(hand.sign_now if free else VrHandSign.NONE, delta)
	var across: float = (_rig.head.global_transform.affine_inverse() * hand.finger()).x
	if _waves[hand.side].update(free and VrHandSign.is_open(hand.pose), across, delta):
		kind = &"wave"
	if kind == VrHandSign.NONE:
		return
	var target: Reactive = seen(SIGHT_DRIVING if driving else SIGHT, driving)
	if target != null:
		_do(kind, target)


func _touch(hand: VrHand, delta: float) -> void:
	var before: Reactive = _touched[hand.side]
	if not is_instance_valid(before):
		before = null
	if not hand.pose.valid or hand.busy != null:
		_touched[hand.side] = null
		return
	var fingers: PackedVector3Array = [hand.finger(), hand.point(VrHandPose.MIDDLE_TIP), hand.point(VrHandPose.PALM)]
	if before != null:
		_left_for[hand.side] = 0.0 if _zone(before, fingers, LET_GO_REACH) != &"" else _left_for[hand.side] + delta
		if _left_for[hand.side] > LET_GO_TIME:
			_touched[hand.side] = null
		return
	for someone: Reactive in _near:
		if not is_instance_valid(someone):
			continue
		var zone: StringName = _zone(someone, fingers, TOUCH_REACH)
		if zone == &"":
			continue
		_touched[hand.side] = someone
		_left_for[hand.side] = 0.0
		var fast: bool = hand.velocity().length() > SLAP_SPEED
		hand.pulse(0.9 if fast else 0.35, 0.08 if fast else 0.04)
		_do(&"slap" if fast else &"fist" if hand.fist.held and zone == &"body" else &"touch" if zone == &"body" else zone, someone)
		return


## Partie du corps touchée ; le nez demande un bout de doigt.
func _zone(someone: Reactive, fingers: PackedVector3Array, reach: float) -> StringName:
	for index: int in fingers.size():
		var zone: StringName = someone.zone(fingers[index], reach)
		if zone != &"":
			return &"head" if zone == &"nose" and index > 0 else zone
	return &""


func _do(kind: StringName, target: Reactive) -> void:
	if not target.react(kind, _rig.head.global_position) or not SHOCKING.has(kind):
		return
	var witness: Reactive = null
	for someone: Reactive in _around(target.global_position, WITNESS_REACH):
		if someone != target and not someone.is_busy() and (witness == null or _gap(someone, target) < _gap(witness, target)):
			witness = someone
	if witness == null:
		return
	await get_tree().create_timer(WITNESS_DELAY, false).timeout
	if is_instance_valid(witness) and is_instance_valid(target) and witness.is_visible_in_tree() and not witness.is_busy():
		witness.react(&"witness", target.global_position)


func _around(center: Vector3, reach: float) -> Array[Reactive]:
	var result: Array[Reactive] = []
	for node: Node in get_tree().get_nodes_in_group(Reactive.GROUP):
		var someone: Reactive = node as Reactive
		if someone.global_position.distance_squared_to(center) < reach * reach and someone.is_visible_in_tree():
			result.append(someone)
	return result


func _in_sight(from: Vector3, to: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, WALLS)
	if _rig.player != null:
		query.exclude = [_rig.player.get_rid()]
	var hit: Dictionary = _rig.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(to) < COVER


static func _gap(a: Reactive, b: Reactive) -> float:
	return a.global_position.distance_to(b.global_position)
