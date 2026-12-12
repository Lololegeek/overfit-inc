class_name Reputation
extends RefCounted
## Réputation de l'entreprise, de 0 à 100. Elle ouvre l'accès aux meilleurs
## clients et augmente le nombre d'offres reçues chaque jour.

const MIN: float = 0.0
const MAX: float = 100.0

var _value: float = 0.0


func _init(initial: float = 0.0) -> void:
	_value = clampf(initial, MIN, MAX)


func value() -> float:
	return _value


## Applique une variation et renvoie la variation réellement appliquée (bornée).
func change(delta: float) -> float:
	var before: float = _value
	_value = clampf(_value + delta, MIN, MAX)
	return _value - before


## Libellé qualitatif affiché au joueur.
func label() -> String:
	if _value < 10.0:
		return "Inconnue"
	if _value < 25.0:
		return "Prometteuse"
	if _value < 45.0:
		return "Reconnue"
	if _value < 70.0:
		return "Respectée"
	return "Incontournable"


func to_dict() -> Dictionary:
	return {"value": _value}


static func from_dict(data: Dictionary) -> Reputation:
	return Reputation.new(float(data.get("value", 0.0)))
