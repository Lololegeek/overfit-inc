class_name SlaResult
extends RefCounted
## Verdict d'une vérification de SLA, avec les mesures qui l'expliquent.

var ok: bool = true
## Raisons lisibles de chaque manquement (vide si ok).
var failures: Array[String] = []
var estimate: InferenceEstimate = null
var score: float = 0.0


func fail(reason: String) -> void:
	ok = false
	failures.append(reason)


func summary() -> String:
	return "SLA tenu" if ok else "; ".join(failures)
