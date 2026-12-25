class_name VrAirStick
extends RefCounted
## Joystick invisible : la main pince n'importe où, ce point devient le centre,
## et l'écart de la main donne la poussée. Le centre se laisse traîner quand la
## main va trop loin : changer d'avis ne demande pas de revenir au départ.
## Tout est à plat, dans le repère du casque ; la hauteur ne compte pas.

## Écarts en mètres : rien, pleine vitesse de marche, course, retour à la marche.
const DEAD: float = 0.022
const FULL: float = 0.1
const RUN: float = 0.17
const WALK_AGAIN: float = 0.135
const LEASH: float = 0.2
## Finesse près du centre, et lissage du tremblement des doigts.
const CURVE: float = 1.3
const SMOOTH: float = 22.0

var center: Vector3 = Vector3.ZERO
var at: Vector3 = Vector3.ZERO
var running: bool = false


func start(point: Vector3) -> void:
	center = point
	at = point
	running = false


func move(point: Vector3, delta: float) -> void:
	at = at.lerp(point, 1.0 - exp(-SMOOTH * delta))
	center.y = at.y
	var gap: Vector3 = offset()
	if gap.length() > LEASH:
		center += gap.normalized() * (gap.length() - LEASH)
	running = gap.length() > (WALK_AGAIN if running else RUN)


func offset() -> Vector3:
	return Vector3(at.x - center.x, 0.0, at.z - center.z)


## Poussée à plat, de longueur 0 à 1.
func push() -> Vector3:
	var gap: Vector3 = offset()
	var length: float = gap.length()
	if length <= DEAD:
		return Vector3.ZERO
	return gap / length * pow(clampf(inverse_lerp(DEAD, FULL, length), 0.0, 1.0), CURVE)
