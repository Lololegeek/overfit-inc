class_name ProductSettings
extends RefCounted
## Réglages des produits vendus en direct : l'API au token, le chatbot et ses
## abonnements, et leurs coups du sort (data/products.json).

const DEFAULT_PATH: String = "res://data/products.json"
const ROOT_KEY: String = "products"

## Qualité (score moyen sur les benchs) pour laquelle le prix de référence est juste.
var quality_reference: float
## Le prix juste suit (qualité / référence) ^ quality_exponent.
var quality_exponent: float
## Jours gardés dans les courbes.
var history_days: int
var api: ApiSettings
var chat: ChatSettings
var events: Array[ProductEvent] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> ProductSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ProductSettings:
	var settings: ProductSettings = ProductSettings.new()
	settings.quality_reference = reader.read_float(data, "quality_reference", context, 1.0, 100.0)
	settings.quality_exponent = reader.read_float(data, "quality_exponent", context, 0.0, 10.0)
	settings.history_days = reader.read_int(data, "history_days", context, 2, 365)
	settings.api = ApiSettings.from_dict(_section(data, "api", context, reader), "%s.api" % context, reader)
	settings.chat = ChatSettings.from_dict(_section(data, "chat", context, reader), "%s.chat" % context, reader)
	for record: Dictionary in reader.read_records(data, "events", context):
		settings.events.append(ProductEvent.from_dict(record, "%s.events" % context, reader))
	return settings


static func euros_to_cents(euros: float) -> int:
	return roundi(euros * EconomySettings.CENTS_PER_EURO)


## Multiplicateur du prix juste selon la qualité du modèle servi.
func quality_factor(quality: float) -> float:
	return pow(maxf(quality, 0.0) / quality_reference, quality_exponent)


static func _section(data: Dictionary, key: String, context: String, reader: DataReader) -> Dictionary:
	var raw: Variant = data.get(key)
	if raw is Dictionary:
		return raw
	reader.add_error(context, "« %s » doit être un objet" % key)
	return {}
