class_name VrGesture
extends RefCounted
## Un geste qui se tient (pincer, serrer le poing) lu sur une mesure bruitée :
## il faut passer un seuil pour le commencer et un autre, plus loin, pour le
## lâcher, sinon la pièce tombe au premier tremblement.

var start_at: float
var stop_at: float
var held: bool = false
## Vrai une seule image, au début et à la fin du geste.
var started: bool = false
var ended: bool = false


## `start` plus petit que `stop` : la mesure est un écart qui se referme.
func _init(start: float, stop: float) -> void:
	start_at = start
	stop_at = stop


func update(value: float) -> void:
	var closing: bool = start_at < stop_at
	var now: bool = held
	if held:
		now = value < stop_at if closing else value > stop_at
	else:
		now = value < start_at if closing else value > start_at
	set_held(now)


func set_held(now: bool) -> void:
	started = now and not held
	ended = held and not now
	held = now
