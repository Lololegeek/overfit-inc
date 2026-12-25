class_name Reactive
extends Node3D
## Quelqu'un (passant, commerçant, robot) qui remarque ce que le joueur lui
## fait : il se tourne vers lui, lâche une réplique, joue une animation, rend
## parfois le geste, et s'énerve si l'on insiste. Posé sous le nœud qui se
## tourne ; on le trouve par le groupe GROUP. Il ne sait pas d'où vient le
## geste : c'est `VrSocial` qui lit les mains.

const GROUP: StringName = &"reactive"
const TURN_SPEED: float = 8.0
## Il oublie un geste au bout de ce temps, en millisecondes.
const MEMORY: int = 45_000
## On peut l'interrompre après ce délai, sauf s'il est par terre.
const INTERRUPT_AFTER: float = 1.3
const GET_UP_TIME: float = 2.4
const SPIN_SPEED: float = 14.0
const HOP_HEIGHT: float = 0.22
const HOP_SPEED: float = 8.0
const HEAD_BONE: String = "Head"
const HIPS_BONE: String = "pelvis"
## Du départ du cou au milieu de la tête, et rayons où une main touche (mètres).
const HEAD_RISE: float = 0.09
const HEAD_RADIUS: float = 0.15
const BODY_RADIUS: float = 0.21
const FACE_FROM: float = 0.055

var family: StringName = ReactionCatalog.PERSON
var current: ReactionDef = null
var _catalog: ReactionCatalog
var _bubble: SpeechBubble
var _animator: AnimationPlayer
var _skeleton: Skeleton3D
var _gesture: PersonGesture
var _head: int = -1
var _hips: int = -1
## Taille et rayon de ceux qui n'ont pas de squelette.
var _height: float = 1.8
var _radius: float = 0.3
## Reste sur place : il reprend ensuite son orientation et son animation.
var _posted: bool = false
var _turns: bool = true
var _from: Vector3 = Vector3.ZERO
var _seconds: float = 0.0
var _getting_up: bool = false
var _home_yaw: float = 0.0
var _home_height: float = 0.0
var _rest_animation: StringName = &""
var _rest_speed: float = 1.0
var _times: Dictionary[StringName, int] = {}
var _last: Dictionary[StringName, int] = {}


## Un personnage : `body` est son modèle. `posted` : il tient un poste
## (commerçant, client) ; `turns` : il peut pivoter (pas s'il est assis).
static func for_person(body: Node3D, catalog: ReactionCatalog, bubble: SpeechBubble, posted: bool, turns: bool = true) -> Reactive:
	var result: Reactive = Reactive.new()
	result._catalog = catalog
	result._bubble = bubble
	result._posted = posted
	result._turns = turns
	result._animator = PersonBuilder.animation_player(body)
	var skeletons: Array[Node] = body.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		result._skeleton = skeletons[0] as Skeleton3D
		result._head = result._skeleton.find_bone(HEAD_BONE)
		result._hips = result._skeleton.find_bone(HIPS_BONE)
	return result


static func for_robot(catalog: ReactionCatalog, bubble: SpeechBubble, height: float, radius: float) -> Reactive:
	var result: Reactive = Reactive.new()
	result.family = ReactionCatalog.ROBOT
	result._catalog = catalog
	result._bubble = bubble
	result._height = height
	result._radius = radius
	return result


func _init() -> void:
	name = "Reactive"
	add_to_group(GROUP)
	set_process(false)


func is_busy() -> bool:
	return current != null


## Le joueur (ou ce qui se passe) est en `from`, repère du monde. Faux si l'on
## n'a pas de réaction à donner maintenant.
func react(kind: StringName, from: Vector3) -> bool:
	if _catalog == null or not is_inside_tree():
		return false
	if is_busy() and (current.stunt == &"fall" or _seconds < INTERRUPT_AFTER):
		return false
	var reaction: ReactionDef = _catalog.find(family, kind, _count(kind))
	if reaction == null:
		return false
	if not is_busy():
		_leave_rest()
	current = reaction
	_from = from
	_seconds = 0.0
	_getting_up = false
	_bubble.say(reaction.pick_line())
	if _animator != null and (_turns or reaction.stunt == &"fall") and _animator.has_animation(reaction.animation):
		_animator.speed_scale = 1.0
		_animator.play(reaction.animation, 0.2)
	if reaction.sound != &"":
		SoundLibrary.play_at(self, reaction.sound, Vector3.UP * 1.4, 0.0, 25.0)
	if reaction.gesture != &"" and _skeleton != null:
		if _gesture == null:
			_gesture = PersonGesture.attach(_skeleton.get_parent())
		if _gesture != null:
			_gesture.raise(reaction.gesture)
	elif _gesture != null:
		_gesture.lower()
	set_process(true)
	return true


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _gesture != null:
		_gesture.advance(delta)
	if current == null:
		_settle(delta)
		return
	_seconds += delta
	var body: Node3D = get_parent_node_3d()
	match current.stunt:
		&"spin":
			body.rotation.y = wrapf(body.rotation.y + SPIN_SPEED * delta, -PI, PI)
		&"hop":
			body.position.y = _home_height + absf(sin(_seconds * HOP_SPEED)) * HOP_HEIGHT
			_face(body, delta)
		&"fall":
			if _seconds < 0.3:
				_face(body, delta)
			elif not _getting_up and _seconds > current.seconds - GET_UP_TIME:
				_getting_up = true
				if _animator != null:
					_animator.play_backwards(current.animation)
		_:
			_face(body, delta)
	if _seconds >= current.seconds:
		_finish(body)


## Milieu de la tête, repère du monde.
func head_point() -> Vector3:
	if _head < 0:
		return global_transform * Vector3(0.0, _height * 0.8, 0.0)
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(_head) * Vector3(0.0, HEAD_RISE, 0.0))


## Où le point touche : &"nose", &"head", &"body", ou vide. `reach` agrandit la zone.
func zone(point: Vector3, reach: float = 0.0) -> StringName:
	if _head < 0:
		var local: Vector3 = to_local(point)
		var beside: float = Vector2(local.x, local.z).length()
		return &"body" if beside < _radius + reach and local.y > -reach and local.y < _height + reach else &""
	var size: float = _skeleton.global_basis.get_scale().y
	var head: Transform3D = _skeleton.global_transform * _skeleton.get_bone_global_pose(_head)
	var gap: Vector3 = point - head_point()
	if gap.length() < HEAD_RADIUS * size + reach:
		var ahead: float = gap.dot(head.basis.z.normalized())
		return &"nose" if ahead > FACE_FROM and gap.dot(head.basis.y.normalized()) < 0.09 else &"head"
	var hips: Vector3 = _skeleton.global_transform * _skeleton.get_bone_global_pose(_hips).origin
	var near: Vector3 = Geometry3D.get_closest_point_to_segment(point, hips, head.origin)
	return &"body" if near.distance_to(point) < BODY_RADIUS * size + reach else &""


func spoken() -> String:
	return _bubble.text


func _count(kind: StringName) -> int:
	var now: int = Time.get_ticks_msec()
	var times: int = _times.get(kind, -1) + 1 if now - _last.get(kind, -MEMORY) < MEMORY else 0
	_times[kind] = times
	_last[kind] = now
	return times


func _leave_rest() -> void:
	var body: Node3D = get_parent_node_3d()
	# Encore en train de se remettre en place : son vrai poste est déjà connu.
	if not (_posted and is_processing()):
		_home_yaw = body.rotation.y
	_home_height = body.position.y
	if _animator != null:
		_rest_animation = _animator.current_animation
		_rest_speed = _animator.speed_scale


func _finish(body: Node3D) -> void:
	current = null
	_bubble.say("")
	body.position.y = _home_height
	if _gesture != null:
		_gesture.lower()
	if _animator != null:
		_animator.speed_scale = _rest_speed
		if _posted and _rest_animation != &"":
			_animator.play(_rest_animation, 0.3)


## Après la réaction : le bras retombe, et celui qui tient un poste s'y remet.
func _settle(delta: float) -> void:
	var body: Node3D = get_parent_node_3d()
	if _posted and _turns:
		body.rotation.y = lerp_angle(body.rotation.y, _home_yaw, clampf(TURN_SPEED * 0.5 * delta, 0.0, 1.0))
	var straight: bool = not _posted or not _turns or absf(angle_difference(body.rotation.y, _home_yaw)) < 0.01
	if straight and (_gesture == null or not _gesture.active):
		if _posted and _turns:
			body.rotation.y = _home_yaw
		set_process(false)


func _face(body: Node3D, delta: float) -> void:
	if not _turns:
		return
	var way: Vector3 = body.get_parent_node_3d().to_local(_from) - body.position if body.get_parent_node_3d() != null else _from - body.position
	if Vector2(way.x, way.z).length_squared() > 0.0001:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(way.x, way.z), clampf(TURN_SPEED * delta, 0.0, 1.0))
