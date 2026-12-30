class_name AgencyDef
extends RefCounted
## Agence de robots à ouvrir dans une autre ville (data/robots.json,
## « agencies ») : de nouveaux clients pour tout l'atelier, un loyer chaque
## jour, et un caractère bien à elle.

## Effets qui se multiplient d'une agence à l'autre.
const MULTIPLIERS: Array[StringName] = [&"market", &"pay", &"incidents"]
## Effets qui s'additionnent : exigence des clients (points de qualité), part d'entretien.
const ADDED: Array[StringName] = [&"quality", &"upkeep"]

var id: StringName
var name: String
var description: String
var price_cents: int
var rent_cents: int
var min_tier: int
var effects: Dictionary[StringName, float] = {}
var open_line: String
## Ce qui s'y passe, de temps en temps, dans le bilan du soir.
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AgencyDef:
	var agency: AgencyDef = AgencyDef.new()
	agency.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, agency.id]
	agency.name = reader.read_string(data, "name", own)
	agency.description = reader.read_string(data, "description", own)
	agency.price_cents = roundi(reader.read_float(data, "price_eur", own, 1.0) * Provider.CENTS_PER_EURO)
	agency.rent_cents = roundi(reader.read_float(data, "rent_eur", own, 0.0) * Provider.CENTS_PER_EURO)
	agency.min_tier = reader.read_int(data, "min_tier", own, 0, 20)
	agency.effects = reader.read_optional_float_map(data, "effects", own)
	for effect: StringName in agency.effects:
		if not MULTIPLIERS.has(effect) and not ADDED.has(effect):
			reader.add_error(own, "effet d'agence inconnu « %s »" % effect)
	agency.open_line = reader.read_string(data, "open_line", own)
	agency.lines = reader.read_string_list(data, "lines", own)
	return agency


func value(effect: StringName) -> float:
	return effects.get(effect, 1.0 if MULTIPLIERS.has(effect) else 0.0)
