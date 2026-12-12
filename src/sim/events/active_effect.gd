class_name ActiveEffect
extends RefCounted
## Effet d'un événement qui dure quelques jours (panne, multiplicateur...).

var event_id: StringName
var effect: StringName
var target: StringName
var value: float
var first_day: int
var last_day: int


func _init(def: EventDef, day: int) -> void:
	event_id = def.id
	effect = def.effect
	target = def.target
	value = def.value
	first_day = day if def.is_same_day() else day + 1
	last_day = first_day + def.days - 1


func is_active(day: int) -> bool:
	return day >= first_day and day <= last_day
