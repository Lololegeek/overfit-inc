class_name Employee
extends RefCounted
## Un membre de l'équipe (ou un candidat) : son nom, son métier, son trait et
## son salaire journalier.

var id: int
var name: String
var role_id: StringName
var quirk_id: StringName
var salary_cents: int
## Jour d'embauche (-1 pour un candidat).
var hired_day: int = -1


func _init(employee_id: int, full_name: String, role: StringName, quirk: StringName, salary: int) -> void:
	id = employee_id
	name = full_name
	role_id = role
	quirk_id = quirk
	salary_cents = salary


func to_dict() -> Dictionary:
	return {"id": id, "name": name, "role_id": String(role_id), "quirk_id": String(quirk_id),
			"salary_cents": salary_cents, "hired_day": hired_day}


static func from_dict(data: Dictionary) -> Employee:
	var employee: Employee = Employee.new(SaveRead.int_of(data, "id"), SaveRead.text(data, "name"),
			SaveRead.id(data, "role_id"), SaveRead.id(data, "quirk_id"), SaveRead.int_of(data, "salary_cents"))
	employee.hired_day = SaveRead.int_of(data, "hired_day", -1)
	return employee
