class_name RobotBrain
extends RefCounted
## Cerveau d'un robot : un modèle (du catalogue ou du labo) gravé dans sa puce,
## à une quantification donnée. La puce du corps limite la taille du modèle ; la
## qualité se mesure comme pour les produits (score moyen aux benchs).

## Marge de mémoire pour le contexte et le système du robot.
const OVERHEAD: float = 1.1


static func memory_gb(model: ModelSpec, quant: Quantization) -> float:
	if model == null or quant == null:
		return INF
	return model.params_b * quant.bits_per_weight / 8.0 * OVERHEAD


static func fits(chassis: RobotChassis, model: ModelSpec, quant: Quantization) -> bool:
	return chassis != null and memory_gb(model, quant) <= chassis.memory_gb


static func quality(model: ModelSpec, quant: Quantization, data: GameData) -> float:
	return ProductMarket.quality(model, quant, data)


## Meilleure quantification qui tient dans la puce (la moins compressée), ou null.
static func best_quant(chassis: RobotChassis, model: ModelSpec, data: GameData) -> Quantization:
	var best: Quantization = null
	for quant: Quantization in data.quantizations.all():
		if fits(chassis, model, quant) and (best == null or quant.bits_per_weight > best.bits_per_weight):
			best = quant
	return best
