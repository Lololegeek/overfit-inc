class_name LevelWatcher
extends RefCounted
## Repère les niveaux atteints pendant la partie. Une nouvelle partie, une
## partie chargée ou le mode Sandbox repartent du niveau déjà atteint, sans
## rien annoncer.

var _company: Company = null
var _known: int = 0


## Niveaux franchis depuis le dernier appel, du plus bas au plus haut (vide au
## premier appel pour une partie donnée).
func poll(company: Company) -> Array[int]:
	var fresh: Array[int] = []
	if company == null:
		return fresh
	var now: int = CompanyLevel.level(company)
	var silent: bool = company != _company or CompanyLevel.everything(company)
	_company = company
	if not silent:
		for number: int in range(_known + 1, now + 1):
			fresh.append(number)
	_known = maxi(_known, now) if not silent else now
	return fresh
