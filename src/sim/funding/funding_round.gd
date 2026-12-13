class_name FundingRound
extends RefCounted
## Une levée de fonds, de la love money à l'entrée en Bourse.

var id: StringName
var name: String
var min_tier: int
## Valorisation plancher, en centimes.
var floor_cents: int
## Part du capital cédée.
var dilution: float
var base_chance: float
var ipo: bool


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FundingRound:
	var round_def: FundingRound = FundingRound.new()
	round_def.id = StringName(reader.read_string(data, "id", context))
	round_def.name = reader.read_string(data, "name", context)
	round_def.min_tier = reader.read_int(data, "min_tier", context, 0, 100)
	round_def.floor_cents = roundi(reader.read_float(data, "floor_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	round_def.dilution = reader.read_float(data, "dilution", context, 0.01, 0.9)
	round_def.base_chance = reader.read_float(data, "base_chance", context, 0.0, 1.0)
	round_def.ipo = reader.read_optional_bool(data, "ipo", context, false)
	return round_def
