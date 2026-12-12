class_name TrainingRun
extends RefCounted
## Entraînement en cours : le projet, le nom du futur modèle et le calcul
## déjà accompli.

var plan: TrainingPlan
var model_id: StringName
var model_name: String
var started_day: int
var progress_pf_days: float = 0.0
var total_pf_days: float


func fraction() -> float:
	return clampf(progress_pf_days / maxf(total_pf_days, 1e-9), 0.0, 1.0)


func is_done() -> bool:
	return progress_pf_days >= total_pf_days


## Jours restants au rythme de la grappe, sans incident.
func days_left(cluster: TrainingCluster) -> int:
	if cluster == null:
		return 0
	return maxi(0, ceili((total_pf_days - progress_pf_days) / cluster.pf_days_per_day))


func to_dict() -> Dictionary:
	return {
		"plan": plan.to_dict(), "model_id": String(model_id), "model_name": model_name,
		"started_day": started_day, "progress_pf_days": progress_pf_days, "total_pf_days": total_pf_days,
	}


static func from_dict(data: Dictionary) -> TrainingRun:
	var run: TrainingRun = TrainingRun.new()
	run.plan = TrainingPlan.from_dict(SaveRead.dict(data, "plan"))
	run.model_id = SaveRead.id(data, "model_id")
	run.model_name = SaveRead.text(data, "model_name")
	run.started_day = SaveRead.int_of(data, "started_day")
	run.progress_pf_days = SaveRead.float_of(data, "progress_pf_days")
	run.total_pf_days = SaveRead.float_of(data, "total_pf_days", 1.0)
	return run
