class_name RobotLine
extends RefCounted
## Une gamme de robots conçue par le joueur : un nom, un corps, un métier, un
## cerveau (modèle + quantification) et la flotte qui en sort de l'atelier.

var id: int
var name: String
var chassis_id: StringName
var job_id: StringName
var model_id: StringName
var quant_id: StringName
## Robots au travail.
var units: int = 0
## Jour où sort chaque robot encore en fabrication.
var pending: Array[int] = []
## Robots perdus (évadés, adoptés, syndiqués…).
var lost: int = 0
var earned_cents: int = 0
var last_revenue_cents: int = 0
var last_success: float = 0.0


func building() -> int:
	return pending.size()


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "chassis": String(chassis_id), "job": String(job_id),
		"model": String(model_id), "quant": String(quant_id), "units": units, "pending": pending.duplicate(),
		"lost": lost, "earned_cents": earned_cents, "last_revenue_cents": last_revenue_cents,
		"last_success": last_success,
	}


static func from_dict(data: Dictionary) -> RobotLine:
	var line: RobotLine = RobotLine.new()
	line.id = SaveRead.int_of(data, "id")
	line.name = SaveRead.text(data, "name", "Robot")
	line.chassis_id = SaveRead.id(data, "chassis")
	line.job_id = SaveRead.id(data, "job")
	line.model_id = SaveRead.id(data, "model")
	line.quant_id = SaveRead.id(data, "quant")
	line.units = maxi(0, SaveRead.int_of(data, "units"))
	for day: float in SaveRead.floats(data, "pending"):
		line.pending.append(int(day))
	line.lost = SaveRead.int_of(data, "lost")
	line.earned_cents = SaveRead.int_of(data, "earned_cents")
	line.last_revenue_cents = SaveRead.int_of(data, "last_revenue_cents")
	line.last_success = SaveRead.float_of(data, "last_success")
	return line
