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
## Prototype monté à l'établi : la chaîne peut le copier.
var prototype: bool = false
## Soin du prototype : multiplie les bêtises de toute la gamme (1 : normal).
var care: float = 1.0
## Jours de travail : le métier qui rentre (`RobotCareer`).
var experience: int = 0
## Métier sur le marché libre, quand une commande de flotte l'en a détournée.
var home_job_id: StringName = &""


func building() -> int:
	return pending.size()


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "chassis": String(chassis_id), "job": String(job_id),
		"model": String(model_id), "quant": String(quant_id), "units": units, "pending": pending.duplicate(),
		"lost": lost, "earned_cents": earned_cents, "last_revenue_cents": last_revenue_cents,
		"last_success": last_success, "prototype": prototype, "care": care,
		"experience": experience, "home_job": String(home_job_id),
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
	# Avant l'atelier, une gamme qui avait des robots était déjà au point.
	var proven: bool = line.units > 0 or line.building() > 0 or line.lost > 0 or line.earned_cents > 0
	line.prototype = SaveRead.bool_of(data, "prototype", proven)
	line.care = SaveRead.float_of(data, "care", 1.0)
	line.experience = maxi(0, SaveRead.int_of(data, "experience"))
	line.home_job_id = SaveRead.id(data, "home_job")
	return line
