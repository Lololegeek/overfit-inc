class_name StreetItem
extends RefCounted
## Article d'une boutique de la rue (data/street_shops.json) : moins cher que
## les applis du PC, mais il peut rater. `value` dépend de l'effet :
## gain en euros (cash), points (reputation, hype), bonus de vitesse du labo
## (lab_speed, en part : 0.4 = +40 %), facteur de pannes (outage, < 1 = mieux) ou
## facteur de bêtises des robots (robot_care, < 1 = mieux).
## Un échec peut frapper ailleurs (`fail_effect`) : le minage sur GPU volés
## rapporte de l'argent, la descente de police coûte de la réputation.

const EFFECTS: Array[StringName] = [&"cash", &"reputation", &"hype", &"lab_speed", &"outage", &"morale", &"robot_care"]
## Effets temporaires, qui demandent une durée (« days »).
const TIMED_EFFECTS: Array[StringName] = [&"lab_speed", &"outage", &"robot_care"]

var id: StringName
var name: String
var description: String
var price_cents: int
var effect: StringName
var value: float
## Durée de l'effet pour lab_speed et outage.
var days: int
var fail_chance: float
## Effet en cas d'échec (réputation ou hype perdue, par exemple), du même
## type que `effect` sauf si `fail_effect` dit autre chose.
var fail_effect: StringName
var fail_value: float
var success_lines: PackedStringArray
var fail_lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> StreetItem:
	var item: StreetItem = StreetItem.new()
	item.id = StringName(reader.read_string(data, "id", context))
	item.name = reader.read_string(data, "name", context)
	item.description = reader.read_string(data, "description", context)
	item.price_cents = roundi(reader.read_float(data, "price_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	item.effect = StringName(reader.read_string(data, "effect", context))
	if not EFFECTS.has(item.effect):
		reader.add_error(context, "effet inconnu « %s »" % item.effect)
	item.value = reader.read_float(data, "value", context)
	item.days = reader.read_int(data, "days", context, 0, 365) if data.has("days") else 0
	if TIMED_EFFECTS.has(item.effect) and item.days <= 0:
		reader.add_error(context, "« days » obligatoire pour l'effet %s" % item.effect)
	item.fail_chance = reader.read_float(data, "fail_chance", context, 0.0, 1.0)
	item.fail_effect = StringName(reader.read_optional_string(data, "fail_effect", context, String(item.effect)))
	if not EFFECTS.has(item.fail_effect):
		reader.add_error(context, "effet d'échec inconnu « %s »" % item.fail_effect)
	item.fail_value = reader.read_optional_float(data, "fail_value", context, 0.0)
	item.success_lines = reader.read_string_list(data, "success_lines", context)
	item.fail_lines = reader.read_string_list(data, "fail_lines", context)
	return item
