class_name RetailSettings
extends RefCounted
## Réglages des commandes de revendeurs (section « retail » des gadgets dans
## data/consumer.json) : une enseigne veut un gros lot d'un gadget, à livrer
## avant une date, payé au prix de gros.

var every_days: int = 10
var offer_days: int = 3
var min_days: int = 6
var max_days: int = 12
var max_active: int = 2
## Prix de gros = prix de vente du joueur × cette part (jamais sous le coût × `min_margin`).
var wholesale_share: float = 0.5
var min_margin: float = 1.3
## Taille du lot : ventes d'un jour (au moins `min_daily`) × ces jours, arrondi à 10.
var demand_days: float = 2.0
var min_daily: float = 5.0
## Taille maximale d'un lot.
var max_units: int = 250
var done_reputation: float = 1.0
var failed_reputation: float = -2.0
## Pénalité d'un lot pas livré à temps, en part de sa valeur.
var penalty_share: float = 0.15
var clients: PackedStringArray
var pitches: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RetailSettings:
	var settings: RetailSettings = RetailSettings.new()
	settings.every_days = reader.read_int(data, "every_days", context, 1, 60)
	settings.offer_days = reader.read_int(data, "offer_days", context, 1, 30)
	settings.min_days = reader.read_int(data, "min_days", context, 1, 60)
	settings.max_days = reader.read_int(data, "max_days", context, settings.min_days, 90)
	settings.max_active = reader.read_int(data, "max_active", context, 1, 10)
	settings.wholesale_share = reader.read_float(data, "wholesale_share", context, 0.1, 1.5)
	settings.min_margin = reader.read_float(data, "min_margin", context, 1.0, 5.0)
	settings.demand_days = reader.read_float(data, "demand_days", context, 0.5, 60.0)
	settings.min_daily = reader.read_float(data, "min_daily", context, 0.0, 1000.0)
	settings.max_units = reader.read_int(data, "max_units", context, 10, 100000)
	settings.done_reputation = reader.read_float(data, "done_reputation", context, 0.0, 20.0)
	settings.failed_reputation = reader.read_float(data, "failed_reputation", context, -20.0, 0.0)
	settings.penalty_share = reader.read_float(data, "penalty_share", context, 0.0, 1.0)
	settings.clients = reader.read_string_list(data, "clients", context)
	settings.pitches = reader.read_string_list(data, "pitches", context)
	return settings
