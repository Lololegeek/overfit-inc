class_name ServiceLevel
extends RefCounted
## Vérifie qu'une machine sert un produit (API ou chatbot) assez vite, compte
## tenu de toute sa charge : contrats, API et chatbot se partagent le débit et
## la mémoire. Même verdict que les SLA des contrats, sans exigence de bench.


static func evaluate(deployment: Deployment, model: ModelSpec, data: GameData, total_concurrent: int,
		kv_tokens: int, prompt_tokens: int, output_tokens: int, min_stream_tps: float, max_response_s: float) -> SlaResult:
	var result: SlaResult = SlaResult.new()
	if deployment == null:
		result.fail("Machine introuvable")
		return result
	if deployment.is_down():
		result.fail("%s en panne" % deployment.name)
		return result
	if not deployment.is_serving() or model == null:
		result.fail("Aucun modèle déployé sur %s" % deployment.name)
		return result
	var quant: Quantization = data.quantizations.find(deployment.quant_id)
	var load: Workload = Workload.new(maxi(total_concurrent, 1), prompt_tokens, output_tokens)
	result.estimate = InferencePerf.estimate(model, quant, deployment.gpu, deployment.gpu_count, load, data.perf, kv_tokens)
	if not result.estimate.fits:
		result.fail("Ne tient pas en VRAM : %.1f Go requis, %.0f Go disponibles"
				% [result.estimate.vram_required_gb, result.estimate.vram_available_gb])
		return result
	if result.estimate.stream_tokens_per_s < min_stream_tps:
		result.fail("Débit %.1f tok/s, %.0f attendus" % [result.estimate.stream_tokens_per_s, min_stream_tps])
	if result.estimate.response_time_s > max_response_s:
		result.fail("Réponse en %.1f s, %.0f s maximum" % [result.estimate.response_time_s, max_response_s])
	return result
