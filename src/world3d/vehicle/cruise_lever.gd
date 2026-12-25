class_name CruiseLever
extends RefCounted
## Levier de vitesse du casque : sa position dit à quelle allure rouler, et il y
## reste quand on le lâche, pour garder les deux mains sur le volant. Au point
## mort, la voiture s'arrête toute seule. Pur calcul, testable sans scène.

## Cran du point mort : autour du milieu, le levier ne demande rien.
const NEUTRAL: float = 0.14
## Fermeté des pédales, par m/s d'écart avec l'allure demandée.
const GAS: float = 0.6
const BRAKE: float = 0.22
const BRAKE_MAX: float = 0.6
## Écart toléré avant de freiner, et freinage au point mort.
const SLACK: float = 0.4
const NEUTRAL_BRAKE: float = 0.28
const STOPPED: float = 0.35
const STEP_KMH: float = 10.0

## De -1 (recule) à 1 (à fond).
var position: float = 0.0


func reset() -> void:
	position = 0.0


## Déplace le levier. Vrai s'il vient de passer un cran (vibration).
func move_to(value: float) -> bool:
	var before: int = _notch()
	position = clampf(value, -1.0, 1.0)
	return _notch() != before


func is_neutral() -> bool:
	return absf(position) < NEUTRAL


## Allure demandée en m/s, négative pour reculer.
func target() -> float:
	if is_neutral():
		return 0.0
	var share: float = (absf(position) - NEUTRAL) / (1.0 - NEUTRAL)
	return share * CarPhysics.MAX_SPEED if position > 0.0 else -share * CarPhysics.MAX_REVERSE


## Pédale à appuyer pour cette vitesse : -1 (frein ou recul) à 1 (gaz).
func pedal(speed: float) -> float:
	var wanted: float = target()
	if wanted == 0.0:
		return -signf(speed) * NEUTRAL_BRAKE if absf(speed) > STOPPED else 0.0
	var way: float = signf(wanted)
	var missing: float = (wanted - speed) * way
	if missing > 0.0:
		return way * minf(1.0, missing * GAS)
	# Trop vite : on laisse filer, puis on freine en douceur.
	return -way * clampf((-missing - SLACK) * BRAKE, 0.0, BRAKE_MAX)


## Ce que le levier demande, écrit au-dessus de lui.
func label() -> String:
	if is_neutral():
		return "Point mort"
	return "%s%d km/h" % ["" if position > 0.0 else "Recule · ", roundi(absf(target()) * 3.6)]


func _notch() -> int:
	return int(target() * 3.6 / STEP_KMH) + (0 if is_neutral() else 100 * int(signf(position)))
