class_name Season
extends RefCounted
## Saison des classements : quelques mois de jeu, puis le palmarès.

var length_days: int


func _init(days: int) -> void:
	length_days = maxi(1, days)


## Numéro de la saison du jour `day` (la première est la saison 1).
@warning_ignore("integer_division")
func number(day: int) -> int:
	return day / length_days + 1


## Jours restants avant le palmarès, le jour même compris.
func days_left(day: int) -> int:
	return length_days - day % length_days


func is_last_day(day: int) -> bool:
	return days_left(day) == 1
