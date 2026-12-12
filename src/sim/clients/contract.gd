class_name Contract
extends RefCounted
## Contrat de service d'inférence : un client paie chaque jour tant que les
## niveaux de service (SLA) sont tenus, et applique une pénalité sinon.

enum Status { OFFERED, ACTIVE, COMPLETED, CANCELLED, EXPIRED }

const STATUS_LABELS: Dictionary[Status, String] = {
	Status.OFFERED: "Offre",
	Status.ACTIVE: "En cours",
	Status.COMPLETED: "Terminé",
	Status.CANCELLED: "Résilié",
	Status.EXPIRED: "Expiré",
}

var id: int
var client_id: StringName
var client_type_name: String
var client_name: String
var request_text: String
var workload: Workload
## SLA : vitesse de génération minimale vue par chaque requête, en tokens/s.
var min_stream_tps: float
## SLA : temps de réponse complet maximal, en secondes.
var max_response_s: float
## SLA : score minimal sur ce bench.
var bench_id: StringName
var min_score: float
var daily_pay_cents: int
var penalty_cents: int
var duration_days: int
var status: Status = Status.OFFERED
## Dernier jour (index) où l'offre peut être acceptée.
var offer_expires_day: int
var deployment_id: StringName = &""
var days_served: int = 0
var days_failed: int = 0
## Résultat du dernier jour servi (null avant le premier jour).
var last_result: SlaResult = null


func is_offer() -> bool:
	return status == Status.OFFERED


func is_active() -> bool:
	return status == Status.ACTIVE


func is_finished() -> bool:
	return status in [Status.COMPLETED, Status.CANCELLED, Status.EXPIRED]


func days_remaining() -> int:
	return duration_days - days_served


## Revenu maximal si chaque jour est tenu.
func total_value_cents() -> int:
	return daily_pay_cents * duration_days


func status_label() -> String:
	return STATUS_LABELS[status]
