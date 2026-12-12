class_name GameClock
extends RefCounted
## Horloge de simulation. Le temps est un entier de ticks : 1 tick = 1 minute in-game.
##
## Aucune notion de temps réel ici (voir TimeScale) : la simulation reste
## déterministe et testable sans lancer le jeu.

const MINUTES_PER_HOUR: int = 60
const HOURS_PER_DAY: int = 24
const TICKS_PER_HOUR: int = MINUTES_PER_HOUR
const TICKS_PER_DAY: int = MINUTES_PER_HOUR * HOURS_PER_DAY

var _tick: int = 0


func _init(start_tick: int = 0) -> void:
	assert(start_tick >= 0, "Le tick de départ ne peut pas être négatif.")
	_tick = start_tick


## Crée une horloge positionnée au jour et à l'heure donnés.
static func at(day_index: int, hour_of_day: int, minute_of_hour: int = 0) -> GameClock:
	assert(hour_of_day >= 0 and hour_of_day < HOURS_PER_DAY)
	assert(minute_of_hour >= 0 and minute_of_hour < MINUTES_PER_HOUR)
	return GameClock.new(day_index * TICKS_PER_DAY + hour_of_day * TICKS_PER_HOUR + minute_of_hour)


func tick() -> int:
	return _tick


## Place l'horloge à un tick précis (chargement d'une sauvegarde).
func set_tick(value: int) -> void:
	assert(value >= 0, "Le tick ne peut pas être négatif.")
	_tick = value


## Jour courant, en partant de 0.
func day() -> int:
	@warning_ignore("integer_division")
	return _tick / TICKS_PER_DAY


func minute_of_day() -> int:
	return _tick % TICKS_PER_DAY


func hour() -> int:
	@warning_ignore("integer_division")
	return minute_of_day() / MINUTES_PER_HOUR


func minute() -> int:
	return minute_of_day() % MINUTES_PER_HOUR


## Avance de `ticks` et renvoie le nombre de changements de jour franchis.
func advance(ticks: int) -> int:
	assert(ticks >= 0, "Le temps ne recule pas.")
	var day_before: int = day()
	_tick += ticks
	return day() - day_before


## Ticks jusqu'à la prochaine occurrence de `hour_of_day:minute_of_hour`, strictement
## dans le futur (à l'heure pile, on attend le lendemain).
func ticks_until(hour_of_day: int, minute_of_hour: int = 0) -> int:
	assert(hour_of_day >= 0 and hour_of_day < HOURS_PER_DAY)
	assert(minute_of_hour >= 0 and minute_of_hour < MINUTES_PER_HOUR)
	var target: int = hour_of_day * TICKS_PER_HOUR + minute_of_hour
	var delta: int = posmod(target - minute_of_day(), TICKS_PER_DAY)
	return TICKS_PER_DAY if delta == 0 else delta


## Fraction de la journée écoulée, de 0.0 (minuit) à 1.0 exclu.
func day_fraction() -> float:
	return float(minute_of_day()) / TICKS_PER_DAY


## Heure lisible, par exemple "Jour 3 · 08:05" (jours affichés à partir de 1).
func format() -> String:
	return "Jour %d · %02d:%02d" % [day() + 1, hour(), minute()]


func to_dict() -> Dictionary:
	return {"tick": _tick}


static func from_dict(data: Dictionary) -> GameClock:
	return GameClock.new(int(data.get("tick", 0)))
