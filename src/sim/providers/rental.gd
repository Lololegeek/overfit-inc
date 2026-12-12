class_name Rental
extends RefCounted
## Contrat de location d'un serveur : chez qui, depuis quand, à quel prix, et
## son historique de pannes (pour l'affichage et les phrases drôles).

var provider_id: StringName
var offer_id: StringName
var since_day: int
var price_per_day_cents: int
## Où l'hébergeur a « installé » le serveur.
var location_text: String
var outages: int = 0
var last_outage_day: int = -1
var last_outage_text: String = ""


func _init(provider: StringName, offer: StringName, day: int, price_cents: int, location: String) -> void:
	provider_id = provider
	offer_id = offer
	since_day = day
	price_per_day_cents = price_cents
	location_text = location


func record_outage(day: int, text: String) -> void:
	outages += 1
	last_outage_day = day
	last_outage_text = text
