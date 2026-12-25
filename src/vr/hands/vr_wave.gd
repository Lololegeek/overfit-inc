class_name VrWave
extends RefCounted
## Faire coucou : la main ouverte qui va et vient de gauche à droite. On compte
## les allers et retours d'au moins SWING mètres dans un temps court.

const SWING: float = 0.045
const SWINGS: int = 3
const WITHIN: float = 1.6

var _turn_at: float = 0.0
var _way: float = 0.0
var _times: PackedFloat32Array = PackedFloat32Array()
var _clock: float = 0.0
var _ready: bool = false


## `across` : position du bout des doigts de gauche à droite, vue par la tête.
## Vrai une fois, au dernier aller-retour.
func update(open: bool, across: float, delta: float) -> bool:
	if not open:
		_ready = false
		_times.clear()
		return false
	if not _ready:
		_ready = true
		_way = 0.0
		_turn_at = across
	_clock += delta
	var moved: float = across - _turn_at
	if _way == 0.0 or moved * _way < 0.0:
		if absf(moved) >= SWING:
			_way = signf(moved)
			_times.append(_clock)
			_turn_at = across
	else:
		# Il continue dans le même sens : le point de retour le suit.
		_turn_at = across
	while not _times.is_empty() and _clock - _times[0] > WITHIN:
		_times.remove_at(0)
	if _times.size() < SWINGS:
		return false
	_times.clear()
	_way = 0.0
	return true
