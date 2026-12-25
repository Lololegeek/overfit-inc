class_name CarCabin
extends Node3D
## L'intérieur de la voiture : planche de bord, volant, levier et compteurs à
## aiguilles. Le même habitacle sert au casque et à la vue du conducteur sur
## écran ; chacun y pose ses mains.

const EYES: Vector3 = Vector3(0.36, 1.13, -0.33)
const WHEEL_AT: Vector3 = Vector3(0.36, 0.77, 0.10)
const WHEEL_TILT: float = -62.0
const WHEEL_RADIUS: float = 0.17
## Demi-épaisseur de la jante.
const RIM: float = 0.0165
const LEVER_AT: Vector3 = Vector3(-0.02, 0.56, 0.02)
const LEVER_TILT: float = 0.42
## Compteurs : centre du bloc, inclinaison, écart des cadrans (comme make_car.py).
const DIALS_AT: Vector3 = Vector3(0.36, 0.922, 0.402)
const DIALS_TILT: float = -16.0
const DIAL_X: float = 0.112
const DIAL_FACE: float = 0.0032
const DIAL_SWEEP: float = 120.0
const TOP_KMH: float = 80.0
const TOP_REVS: float = 6.0
const IDLE_REVS: float = 0.9
const REVS_PER_KMH: float = 0.055
const NEEDLE_SPEED: float = 9.0

var wheel: Node3D = Node3D.new()
var lever: Node3D = Node3D.new()
## Point de vue du conducteur, tourné vers la route.
var seat: Node3D = Node3D.new()
var _needles: Array[Node3D] = [Node3D.new(), Node3D.new()]
var _shares: Array[float] = [0.0, 0.0]
var _digits: Label3D = Label3D.new()


static func create(paint: Color) -> CarCabin:
	var cabin: CarCabin = CarCabin.new()
	cabin.name = "Cabin"
	cabin.add_child(PartModel.create("vr/cockpit", paint))
	cabin.wheel.name = "Wheel"
	cabin.wheel.add_child(PartModel.create("vr/steering_wheel"))
	cabin.add_child(cabin.wheel)
	cabin.lever.name = "Lever"
	cabin.lever.position = LEVER_AT
	cabin.lever.add_child(PartModel.create("vr/drive_lever"))
	cabin.add_child(cabin.lever)
	cabin.seat.name = "Seat"
	cabin.seat.position = EYES
	cabin.seat.rotation.y = PI
	cabin.add_child(cabin.seat)
	cabin._add_dials()
	cabin.turn_wheel(0.0)
	return cabin


## Repère du volant : +y vers le conducteur, +z vers le haut de la jante.
static func wheel_frame(turn: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(WHEEL_TILT)) * Basis(Vector3.UP, turn), WHEEL_AT)


## `turn` : angle du volant en radians, positif vers la gauche.
func turn_wheel(turn: float) -> void:
	wheel.transform = wheel_frame(turn)


## `push` : -1 (recule) à 1 (avance).
func set_lever(push: float) -> void:
	lever.rotation.x = push * LEVER_TILT


func show_speed(kmh: int, delta: float) -> void:
	var speed: float = absf(kmh)
	_digits.text = "%d" % roundi(speed)
	var wanted: Array[float] = [speed / TOP_KMH, (IDLE_REVS + speed * REVS_PER_KMH) / TOP_REVS]
	for i: int in 2:
		_shares[i] = lerpf(_shares[i], clampf(wanted[i], 0.0, 1.0), 1.0 - exp(-NEEDLE_SPEED * delta))
		_needles[i].rotation.z = needle_angle(_shares[i])


## Angle d'une aiguille pour une part du cadran (0 : butée basse, 1 : à fond).
static func needle_angle(share: float) -> float:
	return deg_to_rad(DIAL_SWEEP * (1.0 - 2.0 * share))


func _add_dials() -> void:
	var dials: Node3D = Node3D.new()
	dials.name = "Dials"
	dials.position = DIALS_AT
	dials.rotation_degrees = Vector3(DIALS_TILT, 180.0, 0.0)
	add_child(dials)
	for i: int in 2:
		_needles[i].position = Vector3(DIAL_X * (-1.0 if i == 0 else 1.0), 0.0, DIAL_FACE)
		_needles[i].add_child(PartModel.create("vr/dial_needle"))
		_needles[i].rotation.z = needle_angle(0.0)
		dials.add_child(_needles[i])
	_digits.name = "Digits"
	_digits.font = UiKit.FONT_BLACK
	_digits.font_size = 64
	_digits.pixel_size = 0.00048
	_digits.modulate = Color(0.4, 0.95, 1.0)
	_digits.position = Vector3(0.0, 0.009, DIAL_FACE)
	dials.add_child(_digits)
