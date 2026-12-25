class_name VrComfort
extends RefCounted
## Réglages de confort du casque : façon de tourner, force de l'anti-nausée,
## main dominante, marche à mains nues. `changed` prévient ceux qui s'en servent.

signal changed

enum Turning { SNAP_30, SNAP_45, SMOOTH }
enum Shield { OFF, LIGHT, MEDIUM, STRONG }

var turning: Turning = Turning.SNAP_30:
	set(value):
		turning = clampi(value, 0, Turning.size() - 1) as Turning
		changed.emit()
## Bords assombris pendant les déplacements artificiels.
var shield: Shield = Shield.MEDIUM:
	set(value):
		shield = clampi(value, 0, Shield.size() - 1) as Shield
		changed.emit()
## Gaucher : montre au poignet droit, joysticks et visée échangés.
var left_handed: bool = false:
	set(value):
		left_handed = value
		changed.emit()

## À mains nues : vrai, la main de la montre sert de joystick ; faux, on ne se
## déplace qu'en se téléportant.
var hand_walk: bool = true:
	set(value):
		hand_walk = value
		changed.emit()


## Degrés par cran de rotation.
func snap_degrees() -> float:
	return 45.0 if turning == Turning.SNAP_45 else 30.0


## Côté de la main qui vise et qui tourne : 0 gauche, 1 droite.
func main_side() -> int:
	return 0 if left_handed else 1


func to_dict() -> Dictionary:
	return {"turning": int(turning), "shield": int(shield), "left_handed": left_handed, "hand_walk": hand_walk}


func read(values: Dictionary) -> void:
	turning = int(values.get("turning", turning)) as Turning
	shield = int(values.get("shield", shield)) as Shield
	left_handed = bool(values.get("left_handed", left_handed))
	hand_walk = bool(values.get("hand_walk", hand_walk))
