class_name StreetOutcome
extends RefCounted
## Résultat d'un achat dans la rue : erreur (pas assez d'argent, déjà acheté
## aujourd'hui), ou réussite/échec avec sa réplique.

var error: String = ""
var success: bool = false
var text: String = ""


static func refused(reason: String) -> StreetOutcome:
	var outcome: StreetOutcome = StreetOutcome.new()
	outcome.error = reason
	return outcome
