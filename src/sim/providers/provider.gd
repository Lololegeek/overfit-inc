class_name Provider
extends RefCounted
## Hébergeur qui loue des serveurs : prix, fiabilité, et tout ce qui peut mal
## tourner (pannes, frais surprise, support) avec ses propres phrases.

const CENTS_PER_EURO: int = 100

var id: StringName
var name: String
var tagline: String
## Promesse affichée en vitrine (pas forcément vraie).
var sla_text: String
var flavor_text: String
## Probabilité réelle qu'un serveur loué tombe en panne un jour donné.
var outage_chance_per_day: float
## Un jour de panne est-il remboursé ?
var refunds_outages: bool
## Dédommagement versé à chaque panne, en centimes (souvent ridicule).
var compensation_cents: int
var surprise_fee_chance_per_day: float
## Fourchette des frais surprise, en centimes.
var surprise_fee_cents: Vector2i
var location_lines: PackedStringArray
var outage_lines: PackedStringArray
var support_lines: PackedStringArray
## Objets des mails du support après une panne.
var support_mail_subjects: PackedStringArray = PackedStringArray(["Incident sur votre serveur"])
var surprise_fee_lines: PackedStringArray
var offers: Array[ServerOffer] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader, gpus: GpuCatalog) -> Provider:
	var provider: Provider = Provider.new()
	provider.id = StringName(reader.read_string(data, "id", context))
	provider.name = reader.read_string(data, "name", context)
	provider.tagline = reader.read_string(data, "tagline", context)
	provider.sla_text = reader.read_string(data, "sla_text", context)
	provider.flavor_text = reader.read_string(data, "flavor_text", context)
	provider.outage_chance_per_day = reader.read_float(data, "outage_chance_per_day", context, 0.0, 1.0)
	provider.refunds_outages = reader.read_optional_bool(data, "refunds_outages", context, false)
	provider.compensation_cents = roundi(reader.read_optional_float(data, "compensation_eur", context, 0.0, 0.0) * CENTS_PER_EURO)
	provider.surprise_fee_chance_per_day = reader.read_optional_float(data, "surprise_fee_chance_per_day", context, 0.0, 0.0, 1.0)
	var fee: Vector2 = reader.read_range(data, "surprise_fee_eur", context, 0.0) * CENTS_PER_EURO
	provider.surprise_fee_cents = Vector2i(roundi(fee.x), roundi(fee.y))
	provider.location_lines = reader.read_string_list(data, "location_lines", context)
	provider.outage_lines = reader.read_string_list(data, "outage_lines", context)
	provider.support_lines = reader.read_string_list(data, "support_lines", context)
	if data.has("support_mail_subjects"):
		provider.support_mail_subjects = reader.read_string_list(data, "support_mail_subjects", context)
	provider.surprise_fee_lines = reader.read_string_list(data, "surprise_fee_lines", context)
	var raw_offers: Variant = data.get("offers")
	if not raw_offers is Array or (raw_offers as Array).is_empty():
		reader.add_error(context, "« offers » doit être une liste non vide")
		return provider
	var list: Array = raw_offers
	for i: int in list.size():
		var offer_context: String = "%s.offers[%d]" % [context, i]
		if not list[i] is Dictionary:
			reader.add_error(offer_context, "une offre doit être un objet")
			continue
		provider.offers.append(ServerOffer.from_dict(list[i] as Dictionary, offer_context, reader, gpus, provider.id))
	return provider


func find_offer(offer_id: StringName) -> ServerOffer:
	for offer: ServerOffer in offers:
		if offer.id == offer_id:
			return offer
	return null


## Phrase tirée au hasard d'une liste, de façon reproductible avec le seed.
static func pick_line(lines: PackedStringArray, rng: RngService) -> String:
	if lines.is_empty():
		return ""
	return lines[rng.next_int_range(0, lines.size() - 1)]
