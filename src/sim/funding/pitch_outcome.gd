class_name PitchOutcome
extends RefCounted
## Résultat d'un pitch : refusé d'office (error), raté ou réussi.

var error: String = ""
var success: bool = false
var text: String = ""
var raised_cents: int = 0


static func refused(reason: String) -> PitchOutcome:
	var outcome: PitchOutcome = PitchOutcome.new()
	outcome.error = reason
	return outcome
