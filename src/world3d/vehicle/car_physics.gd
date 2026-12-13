class_name CarPhysics
extends RefCounted
## Conduite arcade, sans moteur physique : une vitesse le long de l'axe de la
## voiture, l'accélérateur, le frein, la marche arrière et un braquage qui
## dépend de la vitesse. Pur calcul, testable sans scène.

const MAX_SPEED: float = 19.0
const MAX_REVERSE: float = 6.0
const ACCELERATION: float = 9.0
const BRAKING: float = 22.0
const DRAG: float = 3.5
const STEER_RATE: float = 1.9
## En dessous de cette vitesse, on braque moins (on ne tourne pas sur place).
const STEER_FULL_SPEED: float = 6.0

var speed: float = 0.0


## Avance d'un pas : `throttle` de -1 (arrière) à 1 (avant), `steer` de -1
## (gauche) à 1 (droite). Renvoie l'angle de lacet à ajouter (radians).
func step(throttle: float, steer: float, delta: float) -> float:
	if throttle > 0.0:
		speed += (BRAKING if speed < 0.0 else ACCELERATION) * throttle * delta
	elif throttle < 0.0:
		speed += (BRAKING if speed > 0.0 else ACCELERATION * 0.6) * throttle * delta
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	speed = clampf(speed, -MAX_REVERSE, MAX_SPEED)
	var grip: float = clampf(absf(speed) / STEER_FULL_SPEED, 0.0, 1.0)
	return -steer * STEER_RATE * grip * signf(speed) * delta


## Choc contre un mur : la voiture rebondit un peu.
func bounce() -> void:
	speed = -speed * 0.25


func kmh() -> int:
	return roundi(absf(speed) * 3.6)
