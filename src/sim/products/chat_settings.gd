class_name ChatSettings
extends RefCounted
## Réglages du chatbot grand public et de ses abonnements (data/products.json, « chat »).
##
## Des utilisateurs gratuits s'inscrivent (plus le quota gratuit est généreux,
## plus il en vient), une partie passe en Pro (plus le quota est serré et le
## prix bas, plus ils convertissent), et chacun peut partir chaque jour.

var name: String
var tagline: String
var min_tier: int
## Prix juste de l'abonnement Pro, en centimes par mois, pour un modèle de qualité de référence.
var reference_price_cents: int
var default_price_cents: int
var price_steps_cents: Array[int] = []
## Quotas gratuits proposés, en messages par jour.
var free_quota_steps: Array[int] = []
var default_free_quota: int
var reference_free_quota: int
var base_signups: float
var market_size: float
var tier_growth: float
## Part des utilisateurs gratuits qui passent en Pro chaque jour, aux réglages de référence.
var conversion: float
var price_elasticity: float
var free_churn: float
var pro_churn: float
## Départs supplémentaires un jour de panne ou de lenteur.
var failure_churn: float
## Messages par jour que voudrait envoyer un utilisateur gratuit (borné par le quota).
var free_messages: int
var pro_messages: int
var messages_per_slot: int
var prompt_tokens: int
var output_tokens: int
var min_stream_tps: float
var max_response_s: float
var failure_reputation: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ChatSettings:
	var settings: ChatSettings = ChatSettings.new()
	settings.name = reader.read_string(data, "name", context)
	settings.tagline = reader.read_string(data, "tagline", context)
	settings.min_tier = reader.read_int(data, "min_tier", context, 0, 10)
	settings.reference_price_cents = ProductSettings.euros_to_cents(reader.read_float(data, "reference_price_eur", context, 0.01, 10000.0))
	settings.default_price_cents = ProductSettings.euros_to_cents(reader.read_float(data, "default_price_eur", context, 0.01, 10000.0))
	for euros: float in reader.read_number_list(data, "price_steps_eur", context, 0.01, 100000.0):
		settings.price_steps_cents.append(ProductSettings.euros_to_cents(euros))
	for quota: float in reader.read_number_list(data, "free_quota_steps", context, 1.0, 10000.0):
		settings.free_quota_steps.append(int(quota))
	settings.default_free_quota = reader.read_int(data, "default_free_quota", context, 1)
	settings.reference_free_quota = reader.read_int(data, "reference_free_quota", context, 1)
	settings.base_signups = reader.read_float(data, "base_signups", context, 0.0, 1e7)
	settings.market_size = reader.read_float(data, "market_size", context, 1.0, 1e10)
	settings.tier_growth = reader.read_float(data, "tier_growth", context, 0.0, 5.0)
	settings.conversion = reader.read_float(data, "conversion", context, 0.0, 1.0)
	settings.price_elasticity = reader.read_float(data, "price_elasticity", context, 0.0, 10.0)
	settings.free_churn = reader.read_float(data, "free_churn", context, 0.0, 1.0)
	settings.pro_churn = reader.read_float(data, "pro_churn", context, 0.0, 1.0)
	settings.failure_churn = reader.read_float(data, "failure_churn", context, 0.0, 1.0)
	settings.free_messages = reader.read_int(data, "free_messages", context, 0)
	settings.pro_messages = reader.read_int(data, "pro_messages", context, 0)
	settings.messages_per_slot = reader.read_int(data, "messages_per_slot", context, 1)
	settings.prompt_tokens = reader.read_int(data, "prompt_tokens", context, 1)
	settings.output_tokens = reader.read_int(data, "output_tokens", context, 1)
	settings.min_stream_tps = reader.read_float(data, "min_stream_tps", context, 0.0, 1000.0)
	settings.max_response_s = reader.read_float(data, "max_response_s", context, 0.1, 10000.0)
	settings.failure_reputation = reader.read_float(data, "failure_reputation", context, -100.0, 0.0)
	if not settings.default_price_cents in settings.price_steps_cents:
		reader.add_error(context, "le prix par défaut doit faire partie de « price_steps_eur »")
	if not settings.default_free_quota in settings.free_quota_steps:
		reader.add_error(context, "le quota par défaut doit faire partie de « free_quota_steps »")
	return settings


func tokens_per_message() -> int:
	return prompt_tokens + output_tokens
