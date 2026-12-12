class_name ClientProfile
extends RefCounted
## Type de client (catalogue data/clients.json) : ce qu'il demande, combien il
## paie et à partir de quelle réputation il accepte de travailler avec vous.
## Les intervalles (Vector2 min, max) servent au tirage des offres.

var id: StringName
var name: String
var flavor_text: String
var min_reputation: float
## Fréquence relative d'apparition parmi les clients accessibles.
var weight: float
var concurrent: Vector2
var prompt_tokens: Vector2
var output_tokens: Vector2
var min_stream_tps: Vector2
var max_response_s: Vector2
## Benchs pouvant servir de critère de qualité (l'un d'eux est tiré par offre).
var quality_benches: PackedStringArray
var min_score: Vector2
var daily_pay_eur: Vector2
## Pénalité d'un jour raté, en fraction du paiement journalier.
var penalty_ratio: float
var duration_days: Vector2
var offer_lifetime_days: Vector2
var names: PackedStringArray
var requests: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ClientProfile:
	var client: ClientProfile = ClientProfile.new()
	client.id = StringName(reader.read_string(data, "id", context))
	client.name = reader.read_string(data, "name", context)
	client.flavor_text = reader.read_string(data, "flavor_text", context)
	client.min_reputation = reader.read_float(data, "min_reputation", context, 0.0, Reputation.MAX)
	client.weight = reader.read_float(data, "weight", context, 0.01, 1000.0)
	client.concurrent = reader.read_range(data, "concurrent", context, 1.0, 1024.0)
	client.prompt_tokens = reader.read_range(data, "prompt_tokens", context, 1.0, 1_000_000.0)
	client.output_tokens = reader.read_range(data, "output_tokens", context, 1.0, 1_000_000.0)
	client.min_stream_tps = reader.read_range(data, "min_stream_tps", context, 0.0, 10_000.0)
	client.max_response_s = reader.read_range(data, "max_response_s", context, 0.1, 10_000.0)
	client.quality_benches = reader.read_string_list(data, "quality_benches", context)
	client.min_score = reader.read_range(data, "min_score", context, 0.0, 100.0)
	client.daily_pay_eur = reader.read_range(data, "daily_pay_eur", context, 0.01, 10_000_000.0)
	client.penalty_ratio = reader.read_float(data, "penalty_ratio", context, 0.0, 100.0)
	client.duration_days = reader.read_range(data, "duration_days", context, 1.0, 3650.0)
	client.offer_lifetime_days = reader.read_range(data, "offer_lifetime_days", context, 1.0, 365.0)
	client.names = reader.read_string_list(data, "names", context)
	client.requests = reader.read_string_list(data, "requests", context)
	return client


func is_available_at(reputation: float) -> bool:
	return reputation >= min_reputation
