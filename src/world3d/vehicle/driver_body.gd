class_name DriverBody
extends Node3D
## Le corps du conducteur vu par ses propres yeux : deux mains sur le volant,
## les manches du sweat, les jambes sous la planche de bord.

## Place des mains sur la jante, volant droit : à dix heures dix, ou presque.
const HOLD: float = 1.36
## Les mains accompagnent le volant jusque-là, puis le laissent glisser.
const HAND_TURN: float = 1.15
const SHOULDERS: float = 0.2
const ELBOW: Vector3 = Vector3(0.36, 0.66, -0.2)
const ELBOW_OUT: float = 0.31

var _poses: Array[VrHandPose] = [VrHandPose.new(0), VrHandPose.new(1)]
var _skins: Array[VrHandSkin] = [VrHandSkin.new(), VrHandSkin.new()]
var _sleeves: Array[Node3D] = []
var _watch: WristWatch = WristWatch.new()


static func create() -> DriverBody:
	var body: DriverBody = DriverBody.new()
	body.name = "Driver"
	body.add_child(PartModel.create("vr/driver_lap"))
	for hand: int in 2:
		body.add_child(body._skins[hand])
		var sleeve: Node3D = PartModel.create("vr/driver_forearm")
		sleeve.name = "Sleeve%d" % hand
		body.add_child(sleeve)
		body._sleeves.append(sleeve)
	body.add_child(body._watch)
	body.hold(0.0)
	return body


func _ready() -> void:
	# Le squelette des mains n'existe qu'en scène : la montre trouve alors sa place.
	hold(0.0)


## L'heure à la montre : `hours` de 0 à 24.
func show_time(hours: float) -> void:
	_watch.show_time(hours)


func pose(hand: int) -> VrHandPose:
	return _poses[hand]


## Pose les mains sur le volant tourné de `turn` radians (positif à gauche).
func hold(turn: float) -> void:
	var wheel: Transform3D = CarCabin.wheel_frame()
	var follow: float = clampf(turn, -HAND_TURN, HAND_TURN)
	for hand: int in 2:
		# La gauche du conducteur est du côté +x de la voiture.
		var side: float = 1.0 if hand == 0 else -1.0
		var elbow: Vector3 = ELBOW + Vector3(side * ELBOW_OUT, 0.0, 0.0)
		RimGrip.apply(_poses[hand], wheel, side * HOLD + follow, elbow)
		_skins[hand].draw(_poses[hand])
		var wrist: Vector3 = _poses[hand].joints[VrHandPose.WRIST]
		if hand == 0:
			_watch.transform = WristWatch.placed(_skins[hand].cuff, hand)
		# La manche part dans l'axe de la main puis file vers le coude.
		var ahead: Vector3 = -_poses[hand].frame().basis.z
		_sleeves[hand].transform = Transform3D(Basis.looking_at(ahead.lerp((wrist - elbow).normalized(), 0.45), Vector3.UP), wrist)
