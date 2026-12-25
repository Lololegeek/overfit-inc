class_name VrPointers
extends Node3D
## Ce que visent et touchent les mains libres : d'abord les écrans (du bout du
## doigt, ou de loin au rayon), puis les choses du monde (portes, lit, objets).
## Pincer active ce qui est visé ; pincer dans le vide sert à se déplacer
## (`VrHandTravel`).

const REACH: float = 3.2
const NEAR: float = 0.07
## On ne vise de loin que ce que l'on regarde à peu près (cosinus).
const IN_SIGHT: float = 0.82
const WORLD_MASK: int = 1 | Interactable.INTERACTION_LAYER

## Écrans qu'on peut toucher en ce moment (tenu par VrDisplay).
var screens: Array[VrScreen] = []
## Action d'interaction à ignorer (l'établi, quand on y travaille déjà).
var muted_action: StringName = &""
var _rig: VrRig
var _grabber: VrGrabber
var _locomotion: VrLocomotion
var _rays: Array[VrRay] = [VrRay.new(), VrRay.new()]
## Écran sous la main, par main, et doigt enfoncé dedans.
var _on: Array[VrScreen] = [null, null]
var _poking: Array[bool] = [false, false]
var _depth: Array[float] = [INF, INF]
var _target: Array[Interactable] = [null, null]


func setup(rig: VrRig, grabber: VrGrabber, locomotion: VrLocomotion) -> void:
	name = "Pointers"
	_rig = rig
	_grabber = grabber
	_locomotion = locomotion
	for ray: VrRay in _rays:
		add_child(ray)


## `world` : on peut agir sur le monde (à pied, aucun menu ouvert).
func advance(world: bool, delta: float) -> void:
	# La main qui appuie déjà garde la souris ; sinon la main dominante passe devant.
	var order: Array[VrHand] = [_rig.main_hand(), _rig.other_hand()]
	var second: VrScreen = _on[order[1].side]
	if second != null and second.is_pressed():
		order.reverse()
	var taken: Array[SubViewport] = []
	for hand: VrHand in order:
		_target[hand.side] = null
		if not hand.pose.valid or (hand.busy != null and hand.busy != self):
			if _locomotion.is_dragging(hand):
				_locomotion.drag(hand, delta)
			_clear(hand)
			continue
		# La main qui marche à mains nues n'agit que sur ce qu'elle touche : viser
		# une porte ou un écran de loin ne doit pas l'empêcher d'avancer.
		var walker: bool = world and _locomotion.travel.is_walker(hand)
		if _touch(hand, taken) or (not (walker and hand.busy == null) and _point_screen(hand, taken, delta)):
			continue
		_leave_screen(hand)
		if world:
			_point_world(hand, walker)
		else:
			_rays[hand.side].put_away()


func target(hand: VrHand) -> Interactable:
	return _target[hand.side]


func ray(hand: VrHand) -> VrRay:
	return _rays[hand.side]


func screen_under(hand: VrHand) -> VrScreen:
	return _on[hand.side]


func is_over_screen(hand: VrHand) -> bool:
	return _on[hand.side] != null


# --- Écrans -------------------------------------------------------------------------

func _touch(hand: VrHand, taken: Array[SubViewport]) -> bool:
	if hand.busy == self and not _poking[hand.side]:
		return false
	var finger: Vector3 = hand.finger()
	var best: VrScreen = null
	var depth: float = INF
	for screen: VrScreen in screens:
		var gap: float = screen.finger_depth(finger)
		if gap < VrScreen.TOUCH_RANGE and gap > -0.08 and absf(gap) < absf(depth) and not taken.has(screen.viewport):
			best = screen
			depth = gap
	if best == null:
		if _poking[hand.side]:
			_poking[hand.side] = false
			hand.busy = null
			_leave_screen(hand)
		_depth[hand.side] = INF
		return false
	_enter(hand, best, taken)
	_rays[hand.side].put_away()
	var pixel: Vector2 = best.pixel_of(finger)
	# Il faut arriver par devant : une main qui passe derrière ne clique pas.
	if not _poking[hand.side] and depth < VrScreen.PRESS_DEPTH and _depth[hand.side] >= VrScreen.PRESS_DEPTH and _depth[hand.side] != INF:
		_poking[hand.side] = true
		hand.busy = self
		best.press(pixel)
		hand.pulse(0.5, 0.02)
	elif _poking[hand.side] and depth > VrScreen.RELEASE_DEPTH:
		_poking[hand.side] = false
		hand.busy = null
		best.release()
	else:
		best.hover(pixel)
	_depth[hand.side] = depth
	return true


func _point_screen(hand: VrHand, taken: Array[SubViewport], delta: float) -> bool:
	var from: Vector3 = hand.aim_origin()
	var direction: Vector3 = hand.aim_direction()
	var best: VrScreen = null
	var found: Dictionary = {}
	for screen: VrScreen in screens:
		if taken.has(screen.viewport) or (hand.busy == self and screen != _on[hand.side]):
			continue
		var hit: Dictionary = screen.hit(from, direction)
		if not hit.is_empty() and (found.is_empty() or float(hit["distance"]) < float(found["distance"])):
			best = screen
			found = hit
	if best == null:
		if hand.busy == self and not hand.pinch.held:
			hand.busy = null
		return hand.busy == self
	_enter(hand, best, taken)
	var pixel: Vector2 = found["pixel"]
	if hand.pinch.started:
		hand.busy = self
		best.press(pixel)
		hand.pulse(0.3, 0.02)
	elif hand.busy == self and not hand.pinch.held:
		best.release()
		hand.busy = null
	else:
		best.hover(pixel)
	var stick: float = hand.stick().y
	if absf(stick) > 0.5 and Engine.get_process_frames() % maxi(1, int(0.07 / maxf(delta, 0.005))) == 0:
		best.wheel(pixel, stick > 0.0)
	_rays[hand.side].aim(from, found["at"], hand.pinch.held)
	return true


func _enter(hand: VrHand, screen: VrScreen, taken: Array[SubViewport]) -> void:
	taken.append(screen.viewport)
	if _on[hand.side] != screen:
		_leave_screen(hand)
		_on[hand.side] = screen


func _leave_screen(hand: VrHand) -> void:
	var screen: VrScreen = _on[hand.side]
	_on[hand.side] = null
	if screen == null or not is_instance_valid(screen):
		return
	for other: VrScreen in _on:
		if other != null and other.viewport == screen.viewport:
			return
	screen.leave()


func _clear(hand: VrHand) -> void:
	_leave_screen(hand)
	_poking[hand.side] = false
	_depth[hand.side] = INF
	if hand.busy == self:
		hand.busy = null
	_rays[hand.side].put_away()


# --- Monde ---------------------------------------------------------------------------

func _point_world(hand: VrHand, only_near: bool) -> void:
	var from: Vector3 = hand.aim_origin()
	var close_prop: LooseProp = _grabber.near(hand)
	if close_prop != null:
		_rays[hand.side].aim(hand.pinch_point(), hand.pinch_point(), true, close_prop.display_name)
		if hand.grab.started:
			_grabber.take(hand, close_prop, false)
		return
	var found: Interactable = _touching(hand)
	var at: Vector3 = hand.pinch_point()
	if found == null and not only_near:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + hand.aim_direction() * REACH, WORLD_MASK)
		query.collide_with_areas = true
		if _rig.player != null:
			query.exclude = [_rig.player.get_rid()]
		var hit: Dictionary = _rig.get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			found = hit["collider"] as Interactable
			at = hit["position"]
			var sight: Vector3 = (at - _rig.head.global_position).normalized()
			if sight.dot(-_rig.head.global_basis.z) < IN_SIGHT:
				found = null
	if found != null and found.action == muted_action:
		found = null
	_target[hand.side] = found
	if found == null:
		_rays[hand.side].put_away()
		if hand.pinch.started:
			_locomotion.begin(hand)
		return
	_rays[hand.side].aim(from if at != hand.pinch_point() else at, at, true, found.prompt)
	if not hand.pinch.started:
		return
	var prop: LooseProp = found.get_parent() as LooseProp
	if prop != null:
		_grabber.take(hand, prop, true)
	else:
		hand.pulse()
		_rays[hand.side].put_away()
		found.interact()


func _touching(hand: VrHand) -> Interactable:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = NEAR
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, hand.pinch_point())
	query.collision_mask = Interactable.INTERACTION_LAYER
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for hit: Dictionary in _rig.get_world_3d().direct_space_state.intersect_shape(query, 4):
		var thing: Interactable = hit["collider"] as Interactable
		if thing != null and thing.action != muted_action:
			return thing
	return null
