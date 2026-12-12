class_name InferencePerf
extends RefCounted
## Formules d'inférence : VRAM, vitesse de génération, débit et latence.
## Fonctions pures, documentées dans docs/FORMULES.md.
##
## Principe : générer un token oblige à relire tous les poids actifs en mémoire,
## donc la génération est limitée par la bande passante. Avec plusieurs requêtes
## en parallèle, les mêmes poids servent à tout le lot, jusqu'au plafond de calcul.

const GB: float = 1e9
const KB_PER_GB: float = 1e6


## VRAM des poids, en Go.
static func weights_gb(model: ModelSpec, quant: Quantization) -> float:
	return model.params_b * quant.bytes_per_weight()


## VRAM du cache KV pour une charge donnée, en Go.
static func kv_cache_gb(model: ModelSpec, workload: Workload) -> float:
	return model.kv_kb_per_token * workload.context_tokens() * workload.concurrent_requests / KB_PER_GB


## VRAM nécessaire pour `kv_tokens` tokens de contexte en mémoire en même temps
## (tous les contrats d'une machine partagent le même cache KV).
static func vram_for_kv_tokens_gb(model: ModelSpec, quant: Quantization, kv_tokens: int, coeffs: PerfCoefficients) -> float:
	var payload: float = weights_gb(model, quant) + model.kv_kb_per_token * kv_tokens / KB_PER_GB
	return payload * (1.0 + coeffs.vram_overhead_ratio) + coeffs.runtime_overhead_gb


## VRAM totale nécessaire, en Go.
static func vram_required_gb(model: ModelSpec, quant: Quantization, workload: Workload, coeffs: PerfCoefficients) -> float:
	var payload: float = weights_gb(model, quant) + kv_cache_gb(model, workload)
	return payload * (1.0 + coeffs.vram_overhead_ratio) + coeffs.runtime_overhead_gb


## Facteur de rendement du parallélisme tensoriel : chaque doublement de GPU
## ne rapporte que `tensor_parallel_efficiency` de son potentiel.
static func parallel_scaling(gpu_count: int, coeffs: PerfCoefficients) -> float:
	assert(gpu_count >= 1)
	return gpu_count * pow(coeffs.tensor_parallel_efficiency, log(gpu_count) / log(2.0))


## Vitesse de génération d'une requête seule, en tokens/s (limite mémoire).
static func single_stream_tokens_per_s(model: ModelSpec, quant: Quantization, gpu: GpuSpec,
		gpu_count: int, coeffs: PerfCoefficients) -> float:
	var bytes_per_token_gb: float = model.active_params_b * quant.bytes_per_weight()
	var bandwidth: float = gpu.bandwidth_gbps * parallel_scaling(gpu_count, coeffs)
	return coeffs.bandwidth_efficiency * bandwidth / bytes_per_token_gb


## Plafond de débit total imposé par le calcul, en tokens/s (2 FLOP par paramètre actif et par token).
static func compute_limit_tokens_per_s(model: ModelSpec, gpu: GpuSpec, gpu_count: int, coeffs: PerfCoefficients) -> float:
	var flops: float = gpu.fp16_tflops * 1e12 * parallel_scaling(gpu_count, coeffs)
	return coeffs.compute_efficiency * flops / (2.0 * model.active_params_b * GB)


## Temps de traitement du prompt d'une requête, en secondes.
static func prefill_seconds(model: ModelSpec, gpu: GpuSpec, gpu_count: int, prompt_tokens: int, coeffs: PerfCoefficients) -> float:
	var flops: float = gpu.fp16_tflops * 1e12 * parallel_scaling(gpu_count, coeffs) * coeffs.prefill_efficiency
	return 2.0 * model.active_params_b * GB * prompt_tokens / flops


## Estimation complète pour `gpu_count` GPU identiques servant `workload`.
static func estimate(model: ModelSpec, quant: Quantization, gpu: GpuSpec, gpu_count: int,
		workload: Workload, coeffs: PerfCoefficients, kv_tokens: int = -1) -> InferenceEstimate:
	assert(gpu_count >= 1, "Il faut au moins un GPU.")
	var result: InferenceEstimate = InferenceEstimate.new()
	result.vram_required_gb = (vram_required_gb(model, quant, workload, coeffs) if kv_tokens < 0
			else vram_for_kv_tokens_gb(model, quant, kv_tokens, coeffs))
	result.vram_available_gb = gpu.vram_gb * gpu_count
	result.fits = result.vram_required_gb <= result.vram_available_gb
	if not result.fits:
		return result

	var memory_bound_total: float = single_stream_tokens_per_s(model, quant, gpu, gpu_count, coeffs) * workload.concurrent_requests
	var compute_cap: float = compute_limit_tokens_per_s(model, gpu, gpu_count, coeffs)
	result.compute_bound = compute_cap < memory_bound_total
	result.total_tokens_per_s = minf(memory_bound_total, compute_cap)
	result.stream_tokens_per_s = result.total_tokens_per_s / workload.concurrent_requests
	result.time_to_first_token_s = prefill_seconds(model, gpu, gpu_count, workload.prompt_tokens, coeffs)
	result.response_time_s = result.time_to_first_token_s + workload.output_tokens / result.stream_tokens_per_s
	return result
