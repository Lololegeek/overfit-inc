class_name ContractGenerator
extends RefCounted
## Tire des offres de contrat à partir des types de clients accessibles.
##
## Chaque exigence est tirée dans l'intervalle du client ; plus l'offre est
## exigeante (charge, débit, latence, score), plus elle paie.


## Choisit un client accessible, pondéré par sa fréquence. Null si aucun.
static func pick_client(clients: Array[ClientProfile], rng: RngService) -> ClientProfile:
	var total: float = 0.0
	for client: ClientProfile in clients:
		total += client.weight
	if total <= 0.0:
		return null
	var roll: float = rng.next_float() * total
	for client: ClientProfile in clients:
		roll -= client.weight
		if roll <= 0.0:
			return client
	return clients[clients.size() - 1]


static func generate(client: ClientProfile, contract_id: int, today: int, rng: RngService) -> Contract:
	var contract: Contract = Contract.new()
	contract.id = contract_id
	contract.client_id = client.id
	contract.client_type_name = client.name
	contract.client_name = client.names[rng.next_int_range(0, client.names.size() - 1)]
	contract.request_text = client.requests[rng.next_int_range(0, client.requests.size() - 1)]

	var concurrency: float = rng.next_float()
	var speed: float = rng.next_float()
	var latency: float = rng.next_float()
	var quality: float = rng.next_float()
	contract.workload = Workload.new(
		roundi(lerpf(client.concurrent.x, client.concurrent.y, concurrency)),
		_round_to(rng.next_float_range(client.prompt_tokens.x, client.prompt_tokens.y), 50),
		_round_to(rng.next_float_range(client.output_tokens.x, client.output_tokens.y), 50))
	contract.min_stream_tps = roundf(lerpf(client.min_stream_tps.x, client.min_stream_tps.y, speed))
	# Latence : t élevé = délai court = plus exigeant.
	contract.max_response_s = roundf(lerpf(client.max_response_s.y, client.max_response_s.x, latency))
	contract.bench_id = StringName(client.quality_benches[rng.next_int_range(0, client.quality_benches.size() - 1)])
	contract.min_score = roundf(lerpf(client.min_score.x, client.min_score.y, quality))

	var difficulty: float = (concurrency + speed + latency + quality) / 4.0
	var pay_eur: float = lerpf(client.daily_pay_eur.x, client.daily_pay_eur.y, difficulty)
	contract.daily_pay_cents = maxi(1, roundi(pay_eur)) * EconomySettings.CENTS_PER_EURO
	contract.penalty_cents = roundi(contract.daily_pay_cents * client.penalty_ratio)
	contract.duration_days = rng.next_int_range(int(client.duration_days.x), int(client.duration_days.y))
	contract.offer_expires_day = today + rng.next_int_range(int(client.offer_lifetime_days.x), int(client.offer_lifetime_days.y)) - 1
	return contract


static func _round_to(value: float, step: int) -> int:
	return maxi(step, roundi(value / step) * step)
