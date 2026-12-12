class_name DayReport
extends RefCounted
## Bilan d'une journée : encaissements, dépenses, réputation et événements notables.

var day: int
var income_cents: int = 0
var expenses_cents: int = 0
var reputation_delta: float = 0.0
var new_offers: int = 0
## Lignes lisibles, dans l'ordre où elles se sont produites.
var lines: Array[String] = []


func net_cents() -> int:
	return income_cents - expenses_cents


func add_income(cents: int, line: String) -> void:
	income_cents += cents
	lines.append(line)


func add_expense(cents: int, line: String) -> void:
	expenses_cents += cents
	lines.append(line)
