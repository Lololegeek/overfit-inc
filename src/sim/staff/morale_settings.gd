class_name MoraleSettings
extends RefCounted
## Réglages du moral de l'équipe (objet « morale » de data/staff.json).

var start: float = 70.0
## Valeur vers laquelle le moral revient doucement chaque jour.
var target: float = 60.0
## Part de l'écart à la cible rattrapée chaque jour.
var drift_per_day: float = 0.05
## Moral perdu par panne du jour (au plus `max_outages_counted` pannes).
var outage_penalty: float = 3.0
var max_outages_counted: int = 3
## Moral perdu par l'équipe restante quand quelqu'un est licencié.
var fire_penalty: float = 10.0
var party_gain: float = 15.0
var party_cost_per_person_eur: float = 40.0
var party_cooldown_days: int = 7
## Sous ce seuil, quelqu'un peut démissionner chaque soir.
var low_threshold: float = 25.0
var quit_chance_low: float = 0.06
## Rendement de l'équipe à 0 et à 100 de moral.
var min_productivity: float = 0.8
var max_productivity: float = 1.15
var quit_lines: PackedStringArray = PackedStringArray()


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> MoraleSettings:
	var settings: MoraleSettings = MoraleSettings.new()
	settings.start = reader.read_float(data, "start", context, 0.0, 100.0)
	settings.target = reader.read_float(data, "target", context, 0.0, 100.0)
	settings.drift_per_day = reader.read_float(data, "drift_per_day", context, 0.0, 1.0)
	settings.outage_penalty = reader.read_float(data, "outage_penalty", context, 0.0, 100.0)
	settings.max_outages_counted = reader.read_int(data, "max_outages_counted", context, 0, 100)
	settings.fire_penalty = reader.read_float(data, "fire_penalty", context, 0.0, 100.0)
	settings.party_gain = reader.read_float(data, "party_gain", context, 0.0, 100.0)
	settings.party_cost_per_person_eur = reader.read_float(data, "party_cost_per_person_eur", context, 0.0, 100000.0)
	settings.party_cooldown_days = reader.read_int(data, "party_cooldown_days", context, 0, 365)
	settings.low_threshold = reader.read_float(data, "low_threshold", context, 0.0, 100.0)
	settings.quit_chance_low = reader.read_float(data, "quit_chance_low", context, 0.0, 1.0)
	settings.min_productivity = reader.read_float(data, "min_productivity", context, 0.0, 2.0)
	settings.max_productivity = reader.read_float(data, "max_productivity", context, settings.min_productivity, 3.0)
	settings.quit_lines = reader.read_string_list(data, "quit_lines", context)
	return settings
