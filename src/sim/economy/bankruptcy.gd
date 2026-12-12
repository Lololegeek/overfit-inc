class_name Bankruptcy
extends RefCounted
## Faillite : la trésorerie peut passer dans le rouge quelques jours, mais
## au-delà du délai de grâce, l'entreprise ferme.

var grace_days: int
var days_in_red: int = 0
var _bankrupt: bool = false


func _init(grace: int) -> void:
	grace_days = grace


func is_bankrupt() -> bool:
	return _bankrupt


## Jours restants avant la faillite si la trésorerie reste négative.
func days_left() -> int:
	return maxi(0, grace_days - days_in_red)


## À appeler chaque soir avec le solde : renvoie vrai le jour de la faillite.
func check(balance_cents: int) -> bool:
	if _bankrupt:
		return false
	if balance_cents >= 0:
		days_in_red = 0
		return false
	days_in_red += 1
	if days_in_red > grace_days:
		_bankrupt = true
		return true
	return false
