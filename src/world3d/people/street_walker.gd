class_name StreetWalker
extends Node3D
## Un passant : il suit son couloir de trottoir (SidewalkLanes), change de
## couloir devant un obstacle, fait demi-tour au bout de la rue, s'arrête
## parfois regarder son téléphone, et quand le joueur lui barre la route il
## s'arrête, se tourne vers lui et lâche une réplique. Un livreur pressé
## (`rush`) sprinte sans s'arrêter et crie en passant. Un geste du joueur
## (Reactive) les arrête tous, ou les fait fuir. Repère : celui de la rue.

enum Stage { WALK, PAUSE, CHAT, REACT, FLEE }

const LOOK_AHEAD: float = 1.3
const LANE_SPEED: float = 1.2
const TURN_SPEED: float = 7.0
const PAUSE_TIME: Vector2 = Vector2(2.0, 5.0)
const CHAT_TIME: float = 3.2
const CHAT_COOLDOWN: float = 14.0
## Le joueur est « sur le chemin » à moins de cette distance, devant.
const BUMP_DISTANCE: float = 1.5
const LABEL_HEIGHT: float = 2.15
## Vitesse à laquelle les animations de marche et de sprint sont jouées telles quelles.
const WALK_ANIM_SPEED: float = 1.3
const SPRINT_ANIM_SPEED: float = 4.0
const SHOUT_TIME: float = 2.5
const FLEE_TIME: float = 5.0
const FLEE_SPEED: float = 4.2

## Os de la main droite des modèles de passants (objet tenu).
const HAND_BONE: String = "hand_r"
var stage: Stage = Stage.WALK
## Sens de marche le long de la route : 1 vers +x, -1 vers -x.
var direction: float = 1.0
var speed: float = 1.2
var lane: float = 0.0
## Livreur pressé : sprint, jamais d'arrêt, il crie au lieu de discuter.
var rush: bool = false
## Ce qui répond aux gestes du joueur ; null sans catalogue de réactions.
var reactive: Reactive = null

var _lanes: SidewalkLanes
var _lines: PackedStringArray
var _rng: RandomNumberGenerator
var _pause_rate: float = 0.0
var _timer: float = 0.0
var _scare: bool = false
var _cooldown: float = 0.0
## Phrases sur l'objet tenu (le gadget du joueur), dites plus souvent que les autres.
var _held_lines: PackedStringArray = []
var _body: Node3D
var _player: AnimationPlayer
var _label: SpeechBubble
var _gait: StringName = &"Walk"


func setup(look: PersonLook, lanes: SidewalkLanes, spot: Vector2, walk_direction: float, walk_speed: float,
		lines: PackedStringArray, pause_rate: float, rng: RandomNumberGenerator) -> void:
	name = "Walker"
	_lanes = lanes
	_lines = lines
	_rng = rng
	_pause_rate = pause_rate
	direction = walk_direction
	speed = walk_speed
	lane = spot.y
	position = Vector3(spot.x, 0.05, spot.y)
	rotation.y = _heading()
	_body = PersonBuilder.build(look, _gait, false)
	add_child(_body)
	_player = PersonBuilder.animation_player(_body)
	_set_pace(speed, rush)
	_label = SpeechLabel.make(LABEL_HEIGHT)
	add_child(_label)


## Fait tenir un objet dans la main droite (un gadget IA du joueur, par
## exemple), ou rien avec `null`.
func carry(item: Node3D, lines: PackedStringArray = []) -> void:
	_held_lines = lines if item != null else PackedStringArray()
	var held: Node = find_child("Carried", true, false)
	if held != null:
		held.get_parent().remove_child(held)
		held.queue_free()
	if item == null or _body == null:
		return
	var skeleton: Skeleton3D = _body.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D \
			if not _body.find_children("*", "Skeleton3D", true, false).is_empty() else null
	if skeleton == null or skeleton.find_bone(HAND_BONE) < 0:
		return
	var hand: BoneAttachment3D = BoneAttachment3D.new()
	hand.name = "Carried"
	hand.bone_name = HAND_BONE
	skeleton.add_child(hand)
	hand.add_child(item)


## Le fait réagir aux gestes du joueur ; à appeler après setup().
func make_reactive(catalog: ReactionCatalog) -> void:
	if catalog == null:
		return
	reactive = Reactive.for_person(_body, catalog, _label, false)
	add_child(reactive)


func is_carrying() -> bool:
	return find_child("Carried", true, false) != null


## En fait un livreur pressé ; à appeler avant setup().
func make_courier() -> void:
	rush = true
	_gait = &"Sprint"


## Avance de `delta` secondes ; `player` est la position du joueur dans le
## repère de la rue.
func advance(delta: float, player: Vector3) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_timer -= delta
	if reactive != null and reactive.is_busy():
		stage = Stage.REACT
		_scare = reactive.current.stunt == &"flee"
		return
	match stage:
		Stage.WALK:
			if rush:
				_rush(delta, player)
				return
			if _in_the_way(player):
				_chat(player)
				return
			_walk(delta)
			if _pause_rate > 0.0 and _rng.randf() < _pause_rate * delta:
				stage = Stage.PAUSE
				_timer = _rng.randf_range(PAUSE_TIME.x, PAUSE_TIME.y)
				_animate(&"Idle")
		Stage.PAUSE:
			if _timer <= 0.0:
				_resume()
		Stage.CHAT:
			_face(Vector2(player.x - position.x, player.z - position.z), delta)
			if _timer <= 0.0:
				_label.say("")
				_resume()
		Stage.REACT:
			_cooldown = CHAT_COOLDOWN
			if _scare:
				_flee(player)
			else:
				_resume()
		Stage.FLEE:
			_walk(delta, FLEE_SPEED)
			if _timer <= 0.0:
				_set_pace(speed, rush)
				_resume()


## Il détale à l'opposé du joueur.
func _flee(player: Vector3) -> void:
	stage = Stage.FLEE
	_timer = FLEE_TIME
	direction = 1.0 if position.x >= player.x else -1.0
	_animate(&"Sprint")
	_set_pace(FLEE_SPEED, true)


func _set_pace(pace: float, sprint: bool) -> void:
	if _player != null:
		_player.speed_scale = pace / (SPRINT_ANIM_SPEED if sprint else WALK_ANIM_SPEED)


func _walk(delta: float, pace: float = speed) -> void:
	var target: float = _lanes.steer(position.x, lane, direction, LOOK_AHEAD)
	if is_nan(target) or position.x * direction > (_lanes.x_max if direction > 0.0 else -_lanes.x_min):
		direction = -direction
		target = lane
	lane = target
	position.z = move_toward(position.z, lane, LANE_SPEED * delta)
	if not _lanes.blocked(position.x + direction * 0.5, position.z):
		position.x += direction * pace * delta
	_face(Vector2(direction * pace, lane - position.z), delta)


## Le livreur ne s'arrête jamais : il crie en doublant le joueur.
func _rush(delta: float, player: Vector3) -> void:
	if _timer <= 0.0 and not _label.text.is_empty():
		_label.say("")
	if _in_the_way(player) or (_cooldown <= 0.0 and _near(player, BUMP_DISTANCE * 2.0)):
		_cooldown = CHAT_COOLDOWN * 0.5
		_timer = SHOUT_TIME
		_label.say(_lines[_rng.randi() % _lines.size()])
	_walk(delta)


func _near(player: Vector3, distance: float) -> bool:
	return Vector2(player.x - position.x, player.z - position.z).length() < distance


func _in_the_way(player: Vector3) -> bool:
	if _cooldown > 0.0:
		return false
	var offset: Vector2 = Vector2(player.x - position.x, player.z - position.z)
	return offset.length() < BUMP_DISTANCE and offset.x * direction > 0.2


func _chat(player: Vector3) -> void:
	stage = Stage.CHAT
	_timer = CHAT_TIME
	_cooldown = CHAT_COOLDOWN
	var pool: PackedStringArray = _held_lines if not _held_lines.is_empty() and _rng.randf() < 0.6 else _lines
	_label.say(pool[_rng.randi() % pool.size()])
	_animate(&"Idle_Talking")
	rotation.y = atan2(player.x - position.x, player.z - position.z)


func _resume() -> void:
	stage = Stage.WALK
	_animate(_gait)


func _animate(animation: StringName) -> void:
	if _player != null and _player.has_animation(animation):
		_player.play(animation, 0.25)


func _heading() -> float:
	return atan2(direction, 0.0)


func _face(motion: Vector2, delta: float) -> void:
	if motion.length_squared() < 0.0001:
		return
	rotation.y = lerp_angle(rotation.y, atan2(motion.x, motion.y), clampf(TURN_SPEED * delta, 0.0, 1.0))
