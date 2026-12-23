class_name GadgetOption
extends RefCounted
## Option d'un gadget (écran, caméra, 5G…) : elle coûte à fabriquer, fait
## monter le prix juste et l'attrait, et peut mal tourner.

var id: StringName
var name: String
var description: String
var cost_cents: int
var price_cents: int
var appeal: float
var incidents: Array[ConsumerIncident] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> GadgetOption:
	var option: GadgetOption = GadgetOption.new()
	option.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, option.id]
	option.name = reader.read_string(data, "name", own)
	option.description = reader.read_string(data, "description", own)
	option.cost_cents = roundi(reader.read_float(data, "cost_eur", own, 0.0) * Provider.CENTS_PER_EURO)
	option.price_cents = roundi(reader.read_float(data, "price_eur", own, 0.0) * Provider.CENTS_PER_EURO)
	option.appeal = reader.read_float(data, "appeal", own, 0.0, 5.0)
	option.incidents = ConsumerIncident.read_list(data, own, reader)
	return option
