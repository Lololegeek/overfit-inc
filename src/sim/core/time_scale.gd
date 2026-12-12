class_name TimeScale
extends RefCounted
## Convertit le temps réel écoulé en ticks de simulation selon la vitesse choisie.
## Référence : 1 jour in-game = 10 minutes réelles à x1.
##
## La fraction de tick non consommée est reportée à l'appel suivant, pour que
## la vitesse moyenne soit exacte quel que soit le framerate.

enum Speed { PAUSED = 0, X1 = 1, X2 = 2, X3 = 3 }

const REAL_SECONDS_PER_DAY_AT_X1: float = 600.0
const TICKS_PER_REAL_SECOND_AT_X1: float = GameClock.TICKS_PER_DAY / REAL_SECONDS_PER_DAY_AT_X1
const CARRY_EPSILON: float = 1e-6

var _speed: Speed = Speed.X1
var _carry: float = 0.0


func speed() -> Speed:
	return _speed


func set_speed(value: Speed) -> void:
	_speed = value


func is_paused() -> bool:
	return _speed == Speed.PAUSED


## Ticks par seconde réelle à la vitesse courante.
func ticks_per_second() -> float:
	return TICKS_PER_REAL_SECOND_AT_X1 * int(_speed)


## Renvoie le nombre de ticks entiers à simuler pour `delta_seconds` de temps réel.
func consume(delta_seconds: float) -> int:
	if is_paused() or delta_seconds <= 0.0:
		return 0
	_carry += delta_seconds * ticks_per_second()
	# La tolérance absorbe les erreurs d'arrondi (1439.9999... doit donner 1440).
	var ticks: int = int(floor(_carry + CARRY_EPSILON))
	_carry -= ticks
	return ticks
