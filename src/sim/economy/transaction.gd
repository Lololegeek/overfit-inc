class_name Transaction
extends RefCounted
## Une ligne du grand livre. Montant en centimes : positif = entrée, négatif = sortie.

var amount_cents: int
var category: StringName
var label: String
var tick: int


func _init(amount: int = 0, category_name: StringName = &"", text: String = "", at_tick: int = 0) -> void:
	amount_cents = amount
	category = category_name
	label = text
	tick = at_tick


func is_income() -> bool:
	return amount_cents > 0


func to_dict() -> Dictionary:
	return {"amount_cents": amount_cents, "category": String(category), "label": label, "tick": tick}


static func from_dict(data: Dictionary) -> Transaction:
	return Transaction.new(
		int(data.get("amount_cents", 0)),
		StringName(str(data.get("category", ""))),
		str(data.get("label", "")),
		int(data.get("tick", 0))
	)
