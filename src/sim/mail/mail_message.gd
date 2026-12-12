class_name MailMessage
extends RefCounted
## Un mail reçu dans la boîte d'Overfit Inc.

const NO_CONTRACT: int = -1

var id: int
var day: int
var from_name: String
var from_address: String
var subject: String
var body: String
## Contrat proposé par ce mail, ou NO_CONTRACT.
var contract_id: int = NO_CONTRACT
var read: bool = false


func _init(sender: String, address: String, title: String, text: String, received_day: int) -> void:
	from_name = sender
	from_address = address
	subject = title
	body = text
	day = received_day


func is_offer() -> bool:
	return contract_id != NO_CONTRACT
