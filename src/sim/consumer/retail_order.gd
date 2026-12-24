class_name RetailOrder
extends RefCounted
## Une commande de revendeur : `units` exemplaires d'un gadget du joueur, payés
## `unit_cents` chacun à la livraison, avant le jour `due_day`. Tant que
## `accepted` est faux, c'est une offre qui expire au jour `expires_day`.

var id: int
var client: String
var pitch: String
var gadget_id: int
var units: int
var unit_cents: int
var due_day: int
var expires_day: int
var accepted: bool = false


func total_cents() -> int:
	return units * unit_cents


func to_dict() -> Dictionary:
	return {
		"id": id, "client": client, "pitch": pitch, "gadget": gadget_id, "units": units, "unit_cents": unit_cents,
		"due_day": due_day, "expires_day": expires_day, "accepted": accepted,
	}


static func from_dict(data: Dictionary) -> RetailOrder:
	var order: RetailOrder = RetailOrder.new()
	order.id = SaveRead.int_of(data, "id")
	order.client = SaveRead.text(data, "client", "Revendeur")
	order.pitch = SaveRead.text(data, "pitch", "")
	order.gadget_id = SaveRead.int_of(data, "gadget")
	order.units = maxi(1, SaveRead.int_of(data, "units", 1))
	order.unit_cents = SaveRead.int_of(data, "unit_cents")
	order.due_day = SaveRead.int_of(data, "due_day")
	order.expires_day = SaveRead.int_of(data, "expires_day")
	order.accepted = SaveRead.bool_of(data, "accepted", false)
	return order
