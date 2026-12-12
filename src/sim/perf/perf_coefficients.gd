class_name PerfCoefficients
extends RefCounted
## Coefficients d'équilibrage des formules d'inférence (data/perf_coefficients.json).
## Les valeurs par défaut reproduisent l'ordre de grandeur des moteurs réels (llama.cpp, vLLM).

const DEFAULT_PATH: String = "res://data/perf_coefficients.json"

## Part de la bande passante mémoire réellement exploitée en génération.
var bandwidth_efficiency: float = 0.6
## Part des TFLOPS exploitée en génération par lots (plafond de débit).
var compute_efficiency: float = 0.45
## Part des TFLOPS exploitée pour traiter le prompt.
var prefill_efficiency: float = 0.5
## Rendement de chaque doublement du nombre de GPU (parallélisme tensoriel).
var tensor_parallel_efficiency: float = 0.85
## VRAM fixe du moteur d'inférence (contexte CUDA/Vulkan, buffers), en Go.
var runtime_overhead_gb: float = 0.6
## Marge proportionnelle (fragmentation, activations).
var vram_overhead_ratio: float = 0.05


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> PerfCoefficients:
	return from_dict(JsonLoader.load_object(path, reader), path, reader)


## Les clés absentes gardent leur valeur par défaut.
static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PerfCoefficients:
	var coeffs: PerfCoefficients = PerfCoefficients.new()
	coeffs.bandwidth_efficiency = reader.read_optional_float(data, "bandwidth_efficiency", context, coeffs.bandwidth_efficiency, 0.01, 1.0)
	coeffs.compute_efficiency = reader.read_optional_float(data, "compute_efficiency", context, coeffs.compute_efficiency, 0.01, 1.0)
	coeffs.prefill_efficiency = reader.read_optional_float(data, "prefill_efficiency", context, coeffs.prefill_efficiency, 0.01, 1.0)
	coeffs.tensor_parallel_efficiency = reader.read_optional_float(data, "tensor_parallel_efficiency", context, coeffs.tensor_parallel_efficiency, 0.1, 1.0)
	coeffs.runtime_overhead_gb = reader.read_optional_float(data, "runtime_overhead_gb", context, coeffs.runtime_overhead_gb, 0.0, 64.0)
	coeffs.vram_overhead_ratio = reader.read_optional_float(data, "vram_overhead_ratio", context, coeffs.vram_overhead_ratio, 0.0, 1.0)
	return coeffs
