class_name SlaCheck
extends RefCounted
## Compare les performances simulées d'un déploiement aux exigences d'un contrat.
##
## Un déploiement partagé sert la somme des requêtes simultanées de tous ses
## contrats : `total_concurrent` inclut celles du contrat vérifié.


## `kv_tokens` : contexte total en mémoire sur la machine (tous ses contrats),
## ou -1 pour ne compter que celui de ce contrat.
## `served` : le modèle chargé, s'il est déjà connu (un modèle du labo n'est pas dans le catalogue).
static func evaluate(contract: Contract, deployment: Deployment, total_concurrent: int, data: GameData,
		served: ModelSpec = null, kv_tokens: int = -1) -> SlaResult:
	var result: SlaResult = SlaResult.new()
	if deployment.is_down():
		result.fail("%s en panne" % deployment.name)
		return result
	if not deployment.is_serving():
		result.fail("Aucun modèle déployé sur %s" % deployment.name)
		return result
	var model: ModelSpec = served if served != null else data.models.find(deployment.model_id)
	if model == null:
		result.fail("Modèle inconnu sur %s" % deployment.name)
		return result
	var quant: Quantization = data.quantizations.find(deployment.quant_id)
	var bench: BenchDef = data.benches.find(contract.bench_id)
	var load: Workload = Workload.new(maxi(total_concurrent, 1),
			contract.workload.prompt_tokens, contract.workload.output_tokens)
	result.estimate = InferencePerf.estimate(model, quant, deployment.gpu, deployment.gpu_count, load, data.perf, kv_tokens)
	result.score = BenchScore.expected(model, quant, bench, data.scaling)
	if not result.estimate.fits:
		result.fail("Ne tient pas en VRAM : %.1f Go requis, %.0f Go disponibles"
				% [result.estimate.vram_required_gb, result.estimate.vram_available_gb])
		return result
	if result.estimate.stream_tokens_per_s < contract.min_stream_tps:
		result.fail("Débit %.1f tok/s, %.0f exigés" % [result.estimate.stream_tokens_per_s, contract.min_stream_tps])
	if result.estimate.response_time_s > contract.max_response_s:
		result.fail("Réponse en %.1f s, %.0f s maximum" % [result.estimate.response_time_s, contract.max_response_s])
	if result.score < contract.min_score:
		result.fail("%s : %.1f, %.0f exigés" % [bench.name, result.score, contract.min_score])
	return result
