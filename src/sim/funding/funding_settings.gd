class_name FundingSettings
extends RefCounted
## Réglages des levées de fonds et de la Bourse (data/funding.json).

const DEFAULT_PATH: String = "res://data/funding.json"
const ROOT_KEY: String = "funding"

var starting_hype: float
var hype_decay_per_day: float
var hype_per_completed_contract: float
var hype_per_model_release: float
var hype_per_season_podium: float
## Valorisation = chiffre d'affaires annuel × ce multiple (au moins le plancher de la levée).
var revenue_multiple: float
## Recette quotidienne des robots que les investisseurs veulent bien croire :
## au-delà, l'atelier enrichit la boîte sans gonfler les levées.
var robot_revenue_cap_cents: int
## La valorisation ne dépasse jamais le plancher de la levée multiplié par ceci (avant hype et style).
var max_premium: float
var success_cooldown_days: int
var failure_cooldown_days: int
var ticker: String
var exchange: String
var shares_outstanding: int
var share_volatility: float
var share_line_chance: float
var rounds: Array[FundingRound] = []
var investors: Array[Investor] = []
var pitch_styles: Array[PitchStyle] = []
var share_lines: PackedStringArray


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> FundingSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FundingSettings:
	var settings: FundingSettings = FundingSettings.new()
	settings.starting_hype = reader.read_float(data, "starting_hype", context, 0.0, Funding.MAX_HYPE)
	settings.hype_decay_per_day = reader.read_float(data, "hype_decay_per_day", context, 0.0, 1.0)
	settings.hype_per_completed_contract = reader.read_float(data, "hype_per_completed_contract", context, 0.0, 100.0)
	settings.hype_per_model_release = reader.read_float(data, "hype_per_model_release", context, 0.0, 100.0)
	settings.hype_per_season_podium = reader.read_float(data, "hype_per_season_podium", context, 0.0, 100.0)
	settings.revenue_multiple = reader.read_float(data, "revenue_multiple", context, 0.0, 1000.0)
	settings.robot_revenue_cap_cents = roundi(reader.read_float(data, "robot_revenue_cap_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	settings.max_premium = reader.read_float(data, "max_premium", context, 1.0, 100.0)
	settings.success_cooldown_days = reader.read_int(data, "success_cooldown_days", context, 0, 365)
	settings.failure_cooldown_days = reader.read_int(data, "failure_cooldown_days", context, 0, 365)
	settings.ticker = reader.read_string(data, "ticker", context)
	settings.exchange = reader.read_string(data, "exchange", context)
	settings.shares_outstanding = reader.read_int(data, "shares_outstanding", context, 1)
	settings.share_volatility = reader.read_float(data, "share_volatility", context, 0.0, 1.0)
	settings.share_line_chance = reader.read_float(data, "share_line_chance", context, 0.0, 1.0)
	settings.share_lines = reader.read_string_list(data, "share_lines", context)
	for record: Dictionary in reader.read_records(data, "rounds", context):
		settings.rounds.append(FundingRound.from_dict(record, "%s.rounds" % context, reader))
	for record: Dictionary in reader.read_records(data, "investors", context):
		settings.investors.append(Investor.from_dict(record, "%s.investors" % context, reader))
	for record: Dictionary in reader.read_records(data, "pitch_styles", context):
		settings.pitch_styles.append(PitchStyle.from_dict(record, "%s.pitch_styles" % context, reader))
	if settings.rounds.is_empty() or settings.pitch_styles.is_empty():
		reader.add_error(context, "il faut au moins une levée et un style de pitch")
	for investor: Investor in settings.investors:
		for round_id: StringName in investor.rounds:
			if settings.find_round(round_id) == null:
				reader.add_error(context, "%s : levée inconnue « %s »" % [investor.id, round_id])
	return settings


func find_round(id: StringName) -> FundingRound:
	for round_def: FundingRound in rounds:
		if round_def.id == id:
			return round_def
	return null


func find_investor(id: StringName) -> Investor:
	for investor: Investor in investors:
		if investor.id == id:
			return investor
	return null


func find_style(id: StringName) -> PitchStyle:
	for style: PitchStyle in pitch_styles:
		if style.id == id:
			return style
	return null


func investors_for(round_id: StringName) -> Array[Investor]:
	return investors.filter(func(investor: Investor) -> bool: return investor.rounds.has(round_id))
