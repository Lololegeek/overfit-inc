class_name FleetSettings
extends RefCounted
## Réglages des commandes de flotte (section « fleet » de data/robots.json) :
## de grandes entreprises louent des robots par dizaines pour quelques jours.

## Jours entre deux offres.
var every_days: int = 5
## Jours pour accepter une offre avant qu'elle parte chez un concurrent.
var offer_days: int = 4
var min_days: int = 7
var max_days: int = 14
## Commandes en cours au plus.
var max_active: int = 3
## Taille de commande : places du métier × ce facteur, par palier.
var tier_units: Array[float] = [0.4, 0.45, 0.6, 1.2, 2.0]
## Paie par robot et par jour = paie du métier × ce facteur.
var pay_factor: float = 1.5
## Prime de fin = robots × paie du métier × ces jours.
var bonus_days: float = 3.0
## Qualité demandée au-delà du minimum du métier.
var quality_margin: float = 8.0
var done_reputation: float = 2.0
var failed_reputation: float = -3.0
## Jours ratés (pas assez de robots ou cerveau trop faible) avant l'échec.
var max_strikes: int = 2
var clients: PackedStringArray
var pitches: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FleetSettings:
	var settings: FleetSettings = FleetSettings.new()
	settings.every_days = reader.read_int(data, "every_days", context, 1, 60)
	settings.offer_days = reader.read_int(data, "offer_days", context, 1, 30)
	settings.min_days = reader.read_int(data, "min_days", context, 1, 60)
	settings.max_days = reader.read_int(data, "max_days", context, settings.min_days, 90)
	settings.max_active = reader.read_int(data, "max_active", context, 1, 10)
	settings.tier_units.clear()
	for value: float in reader.read_number_list(data, "tier_units", context, 0.0, 20.0):
		settings.tier_units.append(value)
	if settings.tier_units.is_empty():
		reader.add_error(context, "« tier_units » vide")
		settings.tier_units.append(1.0)
	settings.pay_factor = reader.read_float(data, "pay_factor", context, 0.1, 20.0)
	settings.bonus_days = reader.read_float(data, "bonus_days", context, 0.0, 60.0)
	settings.quality_margin = reader.read_float(data, "quality_margin", context, 0.0, 50.0)
	settings.done_reputation = reader.read_float(data, "done_reputation", context, 0.0, 20.0)
	settings.failed_reputation = reader.read_float(data, "failed_reputation", context, -20.0, 0.0)
	settings.max_strikes = reader.read_int(data, "max_strikes", context, 1, 10)
	settings.clients = reader.read_string_list(data, "clients", context)
	settings.pitches = reader.read_string_list(data, "pitches", context)
	return settings


func units_factor(tier_index: int) -> float:
	return tier_units[clampi(tier_index, 0, tier_units.size() - 1)]
