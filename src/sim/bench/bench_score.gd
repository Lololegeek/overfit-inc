class_name BenchScore
extends RefCounted
## Score d'un modèle sur un benchmark, à partir de sa perte (voir ModelQuality).
## Formules documentées dans docs/FORMULES.md.


## Perte du modèle pour ce bench : perte quantifiée moins le bonus du domaine.
static func bench_loss(model: ModelSpec, quant: Quantization, bench: BenchDef, scaling: ScalingCoefficients) -> float:
	return ModelQuality.loss(model, quant, scaling) - model.skill_bonus(bench.category)


## Score attendu, sans bruit, dans [floor, ceiling].
static func expected(model: ModelSpec, quant: Quantization, bench: BenchDef, scaling: ScalingCoefficients) -> float:
	var x: float = (bench.midpoint_loss - bench_loss(model, quant, bench, scaling)) / bench.loss_scale
	var progress: float = 1.0 / (1.0 + exp(-x))
	return bench.floor + (bench.ceiling - bench.floor) * progress


## Une évaluation réelle : score attendu plus un bruit gaussien, borné à [floor, ceiling].
static func evaluate(model: ModelSpec, quant: Quantization, bench: BenchDef,
		scaling: ScalingCoefficients, rng: RngService) -> float:
	var score: float = expected(model, quant, bench, scaling) + rng.next_normal(0.0, bench.noise_stddev)
	return clampf(score, bench.floor, bench.ceiling)
