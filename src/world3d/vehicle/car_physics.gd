class_name CarPhysics
extends RefCounted
## Physique de la voiture, modèle « bicyclette » : deux essieux, des pneus qui
## adhèrent selon leur angle de dérive (jusqu'à une limite d'adhérence), une
## masse et une inertie, un moteur qui s'essouffle vers la vitesse maximale,
## des freins, une résistance de l'air et au roulement. Le volant tourne
## progressivement et braque moins vite à haute vitesse. Au pas, on passe à un
## modèle géométrique (la voiture pivote autour de l'essieu arrière, jamais sur
## elle-même). Pur calcul, testable sans scène.
##
## Repère de la voiture : `speed` le long de son axe (+z, l'avant), `lateral`
## vers sa gauche (+x), `yaw_rate` positif quand elle tourne à gauche.

const MASS: float = 1150.0
const INERTIA: float = 1650.0
## Distances du centre de gravité aux essieux avant et arrière.
const CG_TO_FRONT: float = 1.2
const CG_TO_REAR: float = 1.2
## Rigidité de dérive des pneus (N/rad) : un peu plus à l'arrière, pour une
## voiture sous-vireuse, stable et facile.
const STIFFNESS_FRONT: float = 52000.0
const STIFFNESS_REAR: float = 62000.0
## Adhérence (fraction du poids) : l'arrière en garde plus que l'avant, pour
## que la voiture élargisse sa trajectoire au lieu de partir en tête-à-queue.
const GRIP_FRONT: float = 1.05
const GRIP_REAR: float = 1.3
const GRAVITY: float = 9.81
const MAX_SPEED: float = 20.0
const MAX_REVERSE: float = 6.0
## Poussée du moteur au démarrage (m/s²), qui tombe à zéro vers MAX_SPEED.
const ACCELERATION: float = 6.5
const REVERSE_ACCELERATION: float = 3.5
const BRAKING: float = 10.5
## Frein moteur et roulement quand on lâche tout, roulement seul sinon (m/s²).
const COAST: float = 1.2
const ROLLING: float = 0.25
const AIR_DRAG: float = 0.0016
## Volant : angle maximal des roues au pas (radians) ; plus vite, il est
## limité pour ne pas demander aux pneus plus que LATERAL_LIMIT g.
const STEER_MAX: float = 0.6
const LATERAL_LIMIT: float = 0.95
const STEER_SPEED: float = 2.6
const STEER_RETURN: float = 4.0
## Sous cette vitesse, le modèle géométrique ; au-dessus, les pneus.
const KINEMATIC_BELOW: float = 1.0
const DYNAMIC_ABOVE: float = 4.0
const SUBSTEP: float = 1.0 / 240.0
## Lissage des accélérations ressenties (pour la caisse qui penche).
const FEEL_SMOOTH: float = 6.0

var speed: float = 0.0
var lateral: float = 0.0
var yaw_rate: float = 0.0
var steer_angle: float = 0.0
## Accélération ressentie, lissée : x vers la gauche, y vers l'avant (m/s²).
var felt: Vector2 = Vector2.ZERO


## Avance d'un pas : `throttle` de -1 (frein, puis marche arrière) à 1, `steer`
## de -1 (gauche) à 1 (droite). Renvoie l'angle de lacet à ajouter (radians).
func step(throttle: float, steer: float, delta: float) -> float:
	_turn_wheel(steer, delta)
	var before: Vector2 = Vector2(lateral, speed)
	var turned: float = 0.0
	var remaining: float = delta
	while remaining > 0.0:
		var dt: float = minf(SUBSTEP, remaining)
		remaining -= dt
		_longitudinal(throttle, dt)
		turned += _lateral(dt) * dt
	if delta > 0.0:
		var accel: Vector2 = (Vector2(lateral, speed) - before) / delta
		accel.x += speed * yaw_rate
		felt = felt.lerp(accel, 1.0 - exp(-FEEL_SMOOTH * delta))
	return turned


## Vitesse dans le repère de la voiture (x à gauche, z vers l'avant).
func local_velocity() -> Vector3:
	return Vector3(lateral, 0.0, speed)


## Après un choc, la vitesse réellement gardée (glissade le long du mur).
## Renvoie la vitesse perdue dans le choc (m/s).
func collide(kept: Vector3) -> float:
	var lost: float = Vector2(lateral - kept.x, speed - kept.z).length()
	lateral = kept.x
	speed = kept.z
	yaw_rate *= 0.5
	return lost


func stop() -> void:
	speed = 0.0
	lateral = 0.0
	yaw_rate = 0.0
	felt = Vector2.ZERO


func kmh() -> int:
	return roundi(absf(speed) * 3.6)


## Angle maximal des roues : beaucoup au pas, juste ce que les pneus tiennent
## à haute vitesse (virage stabilisé à LATERAL_LIMIT g, sous-virage compris).
func max_steer() -> float:
	var wheelbase: float = CG_TO_FRONT + CG_TO_REAR
	var understeer: float = MASS / wheelbase * (CG_TO_REAR / STIFFNESS_FRONT - CG_TO_FRONT / STIFFNESS_REAR)
	var squared: float = maxf(0.001, speed * speed)
	return minf(STEER_MAX, LATERAL_LIMIT * GRAVITY * (wheelbase + understeer * squared) / squared)


func _turn_wheel(steer: float, delta: float) -> void:
	var target: float = -steer * max_steer()
	var rate: float = STEER_RETURN if absf(target) < absf(steer_angle) else STEER_SPEED
	steer_angle = move_toward(steer_angle, target, rate * delta)


func _longitudinal(throttle: float, dt: float) -> void:
	var accel: float = 0.0
	if throttle > 0.0:
		if speed < -0.3:
			accel = BRAKING * throttle
		else:
			accel = ACCELERATION * throttle * sqrt(clampf(1.0 - speed / MAX_SPEED, 0.0, 1.0))
	elif throttle < 0.0:
		if speed > 0.3:
			accel = BRAKING * throttle
		else:
			accel = REVERSE_ACCELERATION * throttle * sqrt(clampf(1.0 + speed / MAX_REVERSE, 0.0, 1.0))
	# Frein moteur quand on lâche tout, roulement et air tout le temps.
	var resist: float = (COAST if throttle == 0.0 else ROLLING) + AIR_DRAG * speed * speed
	speed = clampf(move_toward(speed, 0.0, resist * dt) + accel * dt, -MAX_REVERSE, MAX_SPEED)


## Dérive et lacet ; renvoie la vitesse de lacet du sous-pas.
func _lateral(dt: float) -> float:
	var wheelbase: float = CG_TO_FRONT + CG_TO_REAR
	var kinematic_rate: float = speed * tan(steer_angle) / wheelbase
	var blend: float = clampf((speed - KINEMATIC_BELOW) / (DYNAMIC_ABOVE - KINEMATIC_BELOW), 0.0, 1.0)
	if blend <= 0.0:
		# Au pas, la voiture tourne autour de son essieu arrière.
		yaw_rate = kinematic_rate
		lateral = move_toward(lateral, CG_TO_REAR * kinematic_rate, 8.0 * dt)
		return yaw_rate
	var axle_load: float = MASS * GRAVITY * 0.5
	var limit_front: float = GRIP_FRONT * axle_load
	var limit_rear: float = GRIP_REAR * axle_load
	var slip_front: float = steer_angle - atan2(lateral + CG_TO_FRONT * yaw_rate, speed)
	var slip_rear: float = -atan2(lateral - CG_TO_REAR * yaw_rate, speed)
	var force_front: float = clampf(STIFFNESS_FRONT * slip_front, -limit_front, limit_front)
	var force_rear: float = clampf(STIFFNESS_REAR * slip_rear, -limit_rear, limit_rear)
	var side: float = (force_front * cos(steer_angle) + force_rear) / MASS - speed * yaw_rate
	var spin: float = (CG_TO_FRONT * force_front * cos(steer_angle) - CG_TO_REAR * force_rear) / INERTIA
	var dynamic_rate: float = yaw_rate + spin * dt
	lateral = lerpf(move_toward(lateral, CG_TO_REAR * kinematic_rate, 8.0 * dt), lateral + side * dt, blend)
	yaw_rate = lerpf(kinematic_rate, dynamic_rate, blend)
	# Le pneu avant qui pousse sur le côté freine un peu la voiture en virage.
	speed -= force_front * sin(steer_angle) / MASS * dt * blend
	return yaw_rate
