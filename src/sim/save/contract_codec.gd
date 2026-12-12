class_name ContractCodec
extends RefCounted
## Contrat ⇄ dictionnaire de sauvegarde.


static func encode(contract: Contract) -> Dictionary:
	return {
		"id": contract.id, "client_id": String(contract.client_id), "client_type_name": contract.client_type_name,
		"client_name": contract.client_name, "request_text": contract.request_text,
		"concurrent": contract.workload.concurrent_requests, "prompt_tokens": contract.workload.prompt_tokens,
		"output_tokens": contract.workload.output_tokens, "min_stream_tps": contract.min_stream_tps,
		"max_response_s": contract.max_response_s, "bench_id": String(contract.bench_id), "min_score": contract.min_score,
		"daily_pay_cents": contract.daily_pay_cents, "penalty_cents": contract.penalty_cents,
		"duration_days": contract.duration_days, "status": contract.status, "offer_expires_day": contract.offer_expires_day,
		"deployment_id": String(contract.deployment_id), "days_served": contract.days_served, "days_failed": contract.days_failed,
	}


static func decode(data: Dictionary) -> Contract:
	var contract: Contract = Contract.new()
	contract.id = SaveRead.int_of(data, "id")
	contract.client_id = SaveRead.id(data, "client_id")
	contract.client_type_name = SaveRead.text(data, "client_type_name")
	contract.client_name = SaveRead.text(data, "client_name")
	contract.request_text = SaveRead.text(data, "request_text")
	contract.workload = Workload.new(SaveRead.int_of(data, "concurrent", 1), SaveRead.int_of(data, "prompt_tokens", 512),
			SaveRead.int_of(data, "output_tokens", 256))
	contract.min_stream_tps = SaveRead.float_of(data, "min_stream_tps")
	contract.max_response_s = SaveRead.float_of(data, "max_response_s")
	contract.bench_id = SaveRead.id(data, "bench_id")
	contract.min_score = SaveRead.float_of(data, "min_score")
	contract.daily_pay_cents = SaveRead.int_of(data, "daily_pay_cents")
	contract.penalty_cents = SaveRead.int_of(data, "penalty_cents")
	contract.duration_days = SaveRead.int_of(data, "duration_days", 1)
	contract.status = clampi(SaveRead.int_of(data, "status"), 0, Contract.Status.size() - 1) as Contract.Status
	contract.offer_expires_day = SaveRead.int_of(data, "offer_expires_day")
	contract.deployment_id = SaveRead.id(data, "deployment_id")
	contract.days_served = SaveRead.int_of(data, "days_served")
	contract.days_failed = SaveRead.int_of(data, "days_failed")
	return contract
