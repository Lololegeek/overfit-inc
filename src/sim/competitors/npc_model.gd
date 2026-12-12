class_name NpcModel
extends RefCounted
## Modèle sorti par un concurrent : son nom, son jour de sortie et ses scores.

var name: String
var released_day: int
var scores: Dictionary[StringName, float] = {}


func _init(model_name: String, day: int, bench_scores: Dictionary[StringName, float]) -> void:
	name = model_name
	released_day = day
	scores = bench_scores


func score(bench_id: StringName) -> float:
	return scores.get(bench_id, 0.0)
