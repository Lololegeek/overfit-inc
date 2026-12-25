class_name VrRig
extends XROrigin3D
## Le corps du joueur dans le casque : la tête, les deux mains, et le lien avec
## le personnage du jeu. Marcher dans sa pièce fait marcher le personnage ;
## quand le jeu déplace le personnage (porte, voiture, lit), tout l'espace de
## jeu suit. Le regard du casque devient celui du personnage.

## On peut se pencher au-dessus d'un meuble sans que le corps le traverse.
const LEAN: float = 0.55
## Hauteur des yeux du personnage, visée quand on joue assis.
const STANDING_EYES: float = 1.6
const SEATED_BELOW: float = 1.3

signal jumped

## Une vraie caméra de casque, ou une caméra ordinaire s'il n'y en a pas.
var head: Camera3D = null
var left: VrHand = VrHand.create(0)
var right: VrHand = VrHand.create(1)
var hands: Array[VrHand] = [left, right]
## Côté de la main dominante, qui vise et tourne (0 gauche, 1 droite). L'autre
## marche au joystick et porte la montre.
var main_side: int = 1
var player: FirstPersonPlayer = null
## Ajout de hauteur pour jouer assis, en mètres.
var lift: float = 0.0
var blackout: VrBlackout = VrBlackout.new()
var vignette: VrVignette = VrVignette.new()
var _last_player: Vector3 = Vector3.ZERO
## Point imposé (chaise du bureau, volant) : le personnage ne suit plus la tête.
var _seat: Node3D = null
var _on_seat: Transform3D = Transform3D.IDENTITY


static func create(with_headset: bool) -> VrRig:
	var rig: VrRig = VrRig.new()
	rig.name = "Rig"
	rig.head = XRCamera3D.new() if with_headset else Camera3D.new()
	return rig


func _ready() -> void:
	head.name = "Head"
	head.near = 0.04
	head.far = 220.0
	head.current = true
	add_child(head)
	head.add_child(blackout)
	head.add_child(vignette)
	for hand: VrHand in hands:
		add_child(hand.controller)
		add_child(hand)


func main_hand() -> VrHand:
	return hands[main_side]


func other_hand() -> VrHand:
	return hands[1 - main_side]


## Prend en charge le personnage d'une partie qui commence.
func follow(target: FirstPersonPlayer) -> void:
	player = target
	_seat = null
	player.teleported.connect(_back_to_player)
	_back_to_player()


## Sans personnage (écran titre) : debout à cet endroit.
func stand_at(point: Vector3, facing: float) -> void:
	player = null
	_seat = null
	recenter(point, facing)


## S'installe à un point de vue du jeu (regard vers -z). `at_height` : la tête
## se met aussi à sa hauteur ; sinon on garde la sienne.
func sit(seat: Node3D, at_height: bool) -> void:
	_seat = null
	var facing: float = _yaw_of(seat.global_basis)
	recenter(Vector3(seat.global_position.x, player.global_position.y if player != null else 0.0, seat.global_position.z), facing)
	if at_height:
		global_position.y += seat.global_position.y - head.global_position.y
	_on_seat = _level(seat).affine_inverse() * global_transform
	_seat = seat


func get_up() -> void:
	if _seat != null:
		_seat = null
		_back_to_player()


func is_seated() -> bool:
	return _seat != null


## Place la tête au-dessus de `point`, regard vers `facing` (0 : vers -z).
func recenter(point: Vector3, facing: float) -> void:
	var looking: float = _yaw_of(head.transform.basis)
	rotation = Vector3(0.0, facing - looking, 0.0)
	var under: Vector3 = Basis(Vector3.UP, rotation.y) * Vector3(head.position.x, 0.0, head.position.z)
	global_position = Vector3(point.x - under.x, point.y + lift, point.z - under.z)
	jumped.emit()


## Tourne sur place, autour de la tête.
func turn(angle: float) -> void:
	var pivot: Vector3 = head.global_position
	global_transform = Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO) * Transform3D(global_basis, global_position - pivot)
	global_position += pivot


## Assis dans son canapé, on garde les yeux à hauteur d'homme.
func set_seated(value: bool) -> void:
	lift = maxf(STANDING_EYES - head.position.y, 0.0) if value else 0.0
	if player != null:
		global_position.y = player.global_position.y + lift


## Allume le réglage assis si la tête est trop basse pour être debout.
func guess_height() -> void:
	if head.position.y > 0.3:
		set_seated(head.position.y < SEATED_BELOW)


func yaw() -> float:
	return _yaw_of(head.global_basis)


## Devant la tête, à plat, à `distance` mètres et décalé de `height`.
func in_front(distance: float, height: float = 0.0) -> Transform3D:
	var level: Basis = Basis(Vector3.UP, yaw())
	return Transform3D(level, head.global_position + level * Vector3(0.0, height, -distance))


## Suit le personnage puis le fait suivre la tête. Après la physique.
func _physics_process(_delta: float) -> void:
	if _seat != null and is_instance_valid(_seat):
		global_transform = _level(_seat) * _on_seat
		return
	if player == null or not is_instance_valid(player):
		return
	var moved: Vector3 = player.global_position - _last_player
	global_position += Vector3(moved.x, 0.0, moved.z)
	# Une marche ou un trottoir se monte en douceur, sans secouer la vue.
	global_position.y = lerpf(global_position.y, player.global_position.y + lift, 0.35)
	if player.is_walking() or player.state() == FirstPersonPlayer.State.LOCKED:
		_walk_under_head()
	_last_player = player.global_position


## Lit les mains et prête le regard au personnage. Une fois par image.
func advance(delta: float) -> void:
	if not head is XRCamera3D:
		_read_head()
	for hand: VrHand in hands:
		hand.update(head.transform, delta)
	if player != null and is_instance_valid(player) and player.is_inside_tree():
		player.see_through(head.global_transform)


## Le corps rejoint la tête ; s'il est bloqué, on tolère de se pencher, puis
## l'espace de jeu recule au lieu de laisser la tête traverser le mur.
func _walk_under_head() -> void:
	var gap: Vector3 = head.global_position - player.global_position
	gap.y = 0.0
	if gap.length() > 0.02:
		var hit: KinematicCollision3D = player.move_and_collide(gap)
		if hit != null:
			player.move_and_collide(hit.get_remainder().slide(hit.get_normal()))
	var left_over: Vector3 = head.global_position - player.global_position
	left_over.y = 0.0
	if left_over.length() > LEAN:
		global_position -= left_over.normalized() * (left_over.length() - LEAN)


## Sans casque (tests, essais sur ordinateur) : la tête vient du seul traqueur.
func _read_head() -> void:
	var tracker: XRPositionalTracker = XRServer.get_tracker(&"head") as XRPositionalTracker
	if tracker != null and tracker.has_pose(&"default"):
		head.transform = tracker.get_pose(&"default").transform


func _back_to_player() -> void:
	if _seat != null or player == null:
		return
	_last_player = player.global_position
	recenter(player.global_position, player.rotation.y)


## Le siège sans son roulis : une vue qui penche donne le mal de mer.
static func _level(seat: Node3D) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _yaw_of(seat.global_basis)), seat.global_position)


static func _yaw_of(basis_: Basis) -> float:
	var ahead: Vector3 = -basis_.z
	# Tête penchée à la verticale : le haut du crâne donne la direction.
	if absf(ahead.y) > 0.9:
		ahead = basis_.y * -signf(ahead.y)
	return atan2(-ahead.x, -ahead.z)
