class_name ApiSettings
extends RefCounted
## Réglages de l'API facturée au token (data/products.json, « api »).
##
## Les développeurs arrivent selon l'attrait de l'entreprise, la taille du
## marché (qui grandit avec le palier) et le prix comparé au prix « juste » du
## modèle servi. Chaque développeur envoie un nombre fixe de requêtes par jour.

var name: String
var tagline: String
var min_tier: int
## Prix juste, en centimes par million de tokens, pour un modèle de qualité de référence.
var reference_price_cents: int
var default_price_cents: int
## Prix proposés à l'écran, en centimes par million de tokens (croissants).
var price_steps_cents: Array[int] = []
var price_elasticity: float
var base_developers: float
## Le marché est multiplié par (1 + palier) ^ tier_growth.
var tier_growth: float
## Part de l'écart à la demande visée comblée chaque jour.
var adoption_rate: float
var requests_per_developer: int
var prompt_tokens: int
var output_tokens: int
## Requêtes par jour servies par une requête simultanée (une « place » de la machine).
var requests_per_slot: int
## Quotas proposés, en requêtes simultanées (0 = illimité).
var quota_steps: Array[int] = []
## Part des développeurs perdue quand toutes les requêtes sont refusées.
var rejection_churn: float
## Part des développeurs perdue un jour de panne ou de lenteur.
var failure_churn: float
var min_stream_tps: float
var max_response_s: float
var failure_reputation: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ApiSettings:
	var settings: ApiSettings = ApiSettings.new()
	settings.name = reader.read_string(data, "name", context)
	settings.tagline = reader.read_string(data, "tagline", context)
	settings.min_tier = reader.read_int(data, "min_tier", context, 0, 10)
	settings.reference_price_cents = ProductSettings.euros_to_cents(reader.read_float(data, "reference_price_eur", context, 0.01, 1000.0))
	settings.default_price_cents = ProductSettings.euros_to_cents(reader.read_float(data, "default_price_eur", context, 0.01, 1000.0))
	for euros: float in reader.read_number_list(data, "price_steps_eur", context, 0.01, 10000.0):
		settings.price_steps_cents.append(ProductSettings.euros_to_cents(euros))
	settings.price_elasticity = reader.read_float(data, "price_elasticity", context, 0.0, 10.0)
	settings.base_developers = reader.read_float(data, "base_developers", context, 0.0, 1e6)
	settings.tier_growth = reader.read_float(data, "tier_growth", context, 0.0, 5.0)
	settings.adoption_rate = reader.read_float(data, "adoption_rate", context, 0.0, 1.0)
	settings.requests_per_developer = reader.read_int(data, "requests_per_developer", context, 1)
	settings.prompt_tokens = reader.read_int(data, "prompt_tokens", context, 1)
	settings.output_tokens = reader.read_int(data, "output_tokens", context, 1)
	settings.requests_per_slot = reader.read_int(data, "requests_per_slot", context, 1)
	for quota: float in reader.read_number_list(data, "quota_steps", context, 0.0, 100000.0):
		settings.quota_steps.append(int(quota))
	settings.rejection_churn = reader.read_float(data, "rejection_churn", context, 0.0, 1.0)
	settings.failure_churn = reader.read_float(data, "failure_churn", context, 0.0, 1.0)
	settings.min_stream_tps = reader.read_float(data, "min_stream_tps", context, 0.0, 1000.0)
	settings.max_response_s = reader.read_float(data, "max_response_s", context, 0.1, 10000.0)
	settings.failure_reputation = reader.read_float(data, "failure_reputation", context, -100.0, 0.0)
	if not settings.default_price_cents in settings.price_steps_cents:
		reader.add_error(context, "le prix par défaut doit faire partie de « price_steps_eur »")
	return settings


## Tokens d'une requête moyenne (prompt et réponse).
func tokens_per_request() -> int:
	return prompt_tokens + output_tokens
