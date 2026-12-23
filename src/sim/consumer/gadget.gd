class_name Gadget
extends RefCounted
## Un gadget IA conçu par le joueur : une forme, des options, l'assistant qui
## vit dedans, un prix de vente, son stock et les lots en fabrication.

var id: int
var name: String
var form_id: StringName
var options: Array[StringName] = []
var assistant_id: int
var price_cents: int
var on_sale: bool = true
var stock: int = 0
## Lots en fabrication : jour de sortie de l'usine et nombre de pièces.
var batches: Array[Dictionary] = []
var sold_total: int = 0
var last_sold: int = 0
var last_revenue_cents: int = 0
var last_demand: float = 0.0
var last_fair_cents: float = 0.0
var earned_cents: int = 0
## Demande fractionnaire reportée au lendemain.
var demand_carry: float = 0.0


func has_option(option_id: StringName) -> bool:
	return options.has(option_id)


func building() -> int:
	var total: int = 0
	for batch: Dictionary in batches:
		total += int(batch.get("units", 0))
	return total


func to_dict() -> Dictionary:
	var option_ids: Array[String] = []
	for option: StringName in options:
		option_ids.append(String(option))
	return {
		"id": id, "name": name, "form": String(form_id), "options": option_ids, "assistant": assistant_id,
		"price_cents": price_cents, "on_sale": on_sale, "stock": stock, "batches": batches.duplicate(true),
		"sold_total": sold_total, "last_sold": last_sold, "last_revenue_cents": last_revenue_cents,
		"last_demand": last_demand, "last_fair_cents": last_fair_cents, "earned_cents": earned_cents,
		"demand_carry": demand_carry,
	}


static func from_dict(data: Dictionary) -> Gadget:
	var gadget: Gadget = Gadget.new()
	gadget.id = SaveRead.int_of(data, "id")
	gadget.name = SaveRead.text(data, "name", "Gadget")
	gadget.form_id = SaveRead.id(data, "form")
	for option: String in SaveRead.texts(data, "options"):
		gadget.options.append(StringName(option))
	gadget.assistant_id = SaveRead.int_of(data, "assistant")
	gadget.price_cents = maxi(0, SaveRead.int_of(data, "price_cents"))
	gadget.on_sale = SaveRead.bool_of(data, "on_sale", true)
	gadget.stock = maxi(0, SaveRead.int_of(data, "stock"))
	for raw: Dictionary in SaveRead.dicts(data, "batches"):
		gadget.batches.append({"day": SaveRead.int_of(raw, "day"), "units": maxi(0, SaveRead.int_of(raw, "units"))})
	gadget.sold_total = SaveRead.int_of(data, "sold_total")
	gadget.last_sold = SaveRead.int_of(data, "last_sold")
	gadget.last_revenue_cents = SaveRead.int_of(data, "last_revenue_cents")
	gadget.last_demand = SaveRead.float_of(data, "last_demand")
	gadget.last_fair_cents = SaveRead.float_of(data, "last_fair_cents")
	gadget.earned_cents = SaveRead.int_of(data, "earned_cents")
	gadget.demand_carry = SaveRead.float_of(data, "demand_carry")
	return gadget
