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
## Réponses proposées (vide pour un mail ordinaire).
var choices: Array[MailChoice] = []
## Chapitre de la saga qui a envoyé ce mail (vide sinon).
var saga_chapter: StringName = &""
## Acheteur d'une offre de rachat (vide sinon).
var acquisition_buyer: StringName = &""
## Réponse donnée et ce qu'on vous a répondu (vide tant qu'on n'a pas répondu).
var answer: String = ""


func _init(sender: String, address: String, title: String, text: String, received_day: int) -> void:
	from_name = sender
	from_address = address
	subject = title
	body = text
	day = received_day


func is_offer() -> bool:
	return contract_id != NO_CONTRACT


## Le mail attend encore une réponse du joueur.
func awaits_answer() -> bool:
	return not choices.is_empty() and answer.is_empty()


func find_choice(choice_id: StringName) -> MailChoice:
	for choice: MailChoice in choices:
		if choice.id == choice_id:
			return choice
	return null
