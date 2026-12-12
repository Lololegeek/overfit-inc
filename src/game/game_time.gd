class_name GameTime
extends Node
## Fait avancer l'horloge de simulation en temps réel selon la vitesse choisie,
## et permet les sauts de temps (dormir). Annonce chaque nouveau jour sur EventBus.

signal advanced(clock: GameClock)
signal speed_changed(speed: TimeScale.Speed)

const START_DAY: int = 0
const START_HOUR: int = 8

var clock: GameClock = GameClock.at(START_DAY, START_HOUR)
var _scale: TimeScale = TimeScale.new()
var _speed_before_pause: TimeScale.Speed = TimeScale.Speed.X1


func _process(delta: float) -> void:
	_advance(_scale.consume(delta))


func speed() -> TimeScale.Speed:
	return _scale.speed()


func set_speed(value: TimeScale.Speed) -> void:
	if value == _scale.speed():
		return
	if value == TimeScale.Speed.PAUSED:
		_speed_before_pause = _scale.speed()
	_scale.set_speed(value)
	speed_changed.emit(value)


func toggle_pause() -> void:
	set_speed(_speed_before_pause if _scale.is_paused() else TimeScale.Speed.PAUSED)


## Avance d'un coup jusqu'à la prochaine `hour_of_day` pile. Retourne les ticks sautés.
func skip_to(hour_of_day: int) -> int:
	var ticks: int = clock.ticks_until(hour_of_day)
	_advance(ticks)
	return ticks


## Saute à un moment précis sans annoncer de nouveau jour (chargement).
func jump_to(tick: int) -> void:
	clock.set_tick(tick)
	advanced.emit(clock)


func _advance(ticks: int) -> void:
	if ticks <= 0:
		return
	var first_new_day: int = clock.day() + 1
	var days_crossed: int = clock.advance(ticks)
	for offset: int in range(days_crossed):
		EventBus.day_started.emit(first_new_day + offset)
	advanced.emit(clock)
