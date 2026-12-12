class_name TierDef
extends RefCounted
## Palier de l'entreprise (data/tiers.json), atteint par la trésorerie seule.

const CENTS_PER_EURO: int = 100

var id: StringName
var name: String
var min_cash_cents: int
## Offres de contrat en plus chaque jour.
var offers_bonus: float
var unlock_text: String
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TierDef:
	var def: TierDef = TierDef.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.name = reader.read_string(data, "name", context)
	def.min_cash_cents = roundi(reader.read_float(data, "min_cash_eur", context, 0.0) * CENTS_PER_EURO)
	def.offers_bonus = reader.read_float(data, "offers_bonus", context, 0.0, 50.0)
	def.unlock_text = reader.read_string(data, "unlock_text", context)
	def.flavor_text = reader.read_string(data, "flavor_text", context)
	return def
