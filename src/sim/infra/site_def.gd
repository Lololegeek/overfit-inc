class_name SiteDef
extends RefCounted
## Lieu où installer ses propres serveurs (data/infrastructure.json) : prix
## d'achat, entretien quotidien, places libres, et rendement énergétique (PUE :
## l'électricité réellement payée pour 1 kWh consommé par les machines).

var id: StringName
var name: String
var price_cents: int
var upkeep_cents_per_day: int
## Nombre de serveurs qu'on peut y installer.
var slots: int
var pue: float
var min_tier: int
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> SiteDef:
	var site: SiteDef = SiteDef.new()
	site.id = StringName(reader.read_string(data, "id", context))
	site.name = reader.read_string(data, "name", context)
	site.price_cents = roundi(reader.read_float(data, "price_eur", context, 0.0) * EconomySettings.CENTS_PER_EURO)
	site.upkeep_cents_per_day = roundi(reader.read_float(data, "upkeep_eur_per_day", context, 0.0) * EconomySettings.CENTS_PER_EURO)
	site.slots = reader.read_int(data, "slots", context, 1, 10_000)
	site.pue = reader.read_float(data, "pue", context, 1.0, 5.0)
	site.min_tier = reader.read_int(data, "min_tier", context, 0, 100)
	site.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	return site


## Un lieu gratuit est possédé dès le début de la partie (le garage).
func is_free() -> bool:
	return price_cents == 0
