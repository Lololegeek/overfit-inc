class_name FleetOrder
extends RefCounted
## Une commande de flotte : un client loue `units` robots d'un métier pendant
## `days_total` jours, payés chaque jour, avec une prime à la fin. Tant que
## `line_id` vaut 0, c'est une offre qui attend une réponse.

var id: int
var client: String
var pitch: String
var job_id: StringName
var units: int
var min_quality: float
var days_total: int
var days_left: int
## Par robot et par jour.
var pay_cents: int
var bonus_cents: int
## Dernier jour pour accepter l'offre.
var expires_day: int
## Gamme qui l'honore (0 : offre pas encore acceptée).
var line_id: int = 0
## Jours ratés (pas assez de robots ou cerveau trop faible).
var strikes: int = 0
var earned_cents: int = 0


func is_offer() -> bool:
	return line_id == 0


func daily_total_cents() -> int:
	return pay_cents * units


func to_dict() -> Dictionary:
	return {
		"id": id, "client": client, "pitch": pitch, "job": String(job_id), "units": units,
		"min_quality": min_quality, "days_total": days_total, "days_left": days_left, "pay_cents": pay_cents,
		"bonus_cents": bonus_cents, "expires_day": expires_day, "line": line_id, "strikes": strikes,
		"earned_cents": earned_cents,
	}


static func from_dict(data: Dictionary) -> FleetOrder:
	var order: FleetOrder = FleetOrder.new()
	order.id = SaveRead.int_of(data, "id")
	order.client = SaveRead.text(data, "client", "Client")
	order.pitch = SaveRead.text(data, "pitch", "")
	order.job_id = SaveRead.id(data, "job")
	order.units = maxi(1, SaveRead.int_of(data, "units", 1))
	order.min_quality = SaveRead.float_of(data, "min_quality")
	order.days_total = maxi(1, SaveRead.int_of(data, "days_total", 1))
	order.days_left = SaveRead.int_of(data, "days_left", order.days_total)
	order.pay_cents = SaveRead.int_of(data, "pay_cents")
	order.bonus_cents = SaveRead.int_of(data, "bonus_cents")
	order.expires_day = SaveRead.int_of(data, "expires_day")
	order.line_id = SaveRead.int_of(data, "line")
	order.strikes = SaveRead.int_of(data, "strikes")
	order.earned_cents = SaveRead.int_of(data, "earned_cents")
	return order
