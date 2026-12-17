class_name AcquisitionSettings
extends RefCounted
## Réglages des offres de rachat (data/acquisitions.json) : quand elles
## arrivent, combien elles valent et ce qu'un refus rapporte.

const DEFAULT_PATH: String = "res://data/acquisitions.json"
const ROOT_KEY: String = "acquisitions"

var min_tier: int = 3
var chance_per_day: float = 0.0
## Jours minimum entre deux offres.
var cooldown_days: int = 30
## Jours pour répondre avant que l'offre n'expire.
var expiry_days: int = 10
## Prix plancher selon le palier, en centimes (index = palier).
var floor_cents_by_tier: Array[int] = []
## Multiple du chiffre d'affaires annuel (revenu du jour × 365).
var revenue_multiple: float = 4.0
var refuse_hype: float = 0.0
var refuse_reputation: float = 0.0
var expired_text: String = ""
var buyers: Array[AcquisitionBuyer] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> AcquisitionSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AcquisitionSettings:
	var settings: AcquisitionSettings = AcquisitionSettings.new()
	settings.min_tier = reader.read_int(data, "min_tier", context, 0, 10)
	settings.chance_per_day = reader.read_float(data, "chance_per_day", context, 0.0, 1.0)
	settings.cooldown_days = reader.read_int(data, "cooldown_days", context, 1, 3650)
	settings.expiry_days = reader.read_int(data, "expiry_days", context, 1, 365)
	for amount: float in reader.read_number_list(data, "floor_eur_by_tier", context, 0.0):
		settings.floor_cents_by_tier.append(roundi(amount * Provider.CENTS_PER_EURO))
	settings.revenue_multiple = reader.read_float(data, "revenue_multiple", context, 0.0, 1000.0)
	settings.refuse_hype = reader.read_float(data, "refuse_hype", context, 0.0, 100.0)
	settings.refuse_reputation = reader.read_float(data, "refuse_reputation", context, 0.0, 20.0)
	settings.expired_text = reader.read_string(data, "expired_text", context)
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "buyers", context):
		var buyer: AcquisitionBuyer = AcquisitionBuyer.from_dict(record, "%s.buyers" % context, reader)
		if ids.has(buyer.id):
			reader.add_error(context, "acheteur en double « %s »" % buyer.id)
		ids[buyer.id] = true
		settings.buyers.append(buyer)
	if settings.buyers.is_empty():
		reader.add_error(context, "il faut au moins un acheteur")
	return settings


func find_buyer(id: StringName) -> AcquisitionBuyer:
	for buyer: AcquisitionBuyer in buyers:
		if buyer.id == id:
			return buyer
	return null


func floor_cents(tier_index: int) -> int:
	if floor_cents_by_tier.is_empty():
		return 0
	return floor_cents_by_tier[clampi(tier_index, 0, floor_cents_by_tier.size() - 1)]
