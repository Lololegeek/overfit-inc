class_name RobotBrainChoice
extends RefCounted
## Un cerveau proposé pour un corps de robot : un modèle et la meilleure
## quantification qui tient dans sa puce, avec sa qualité. Trié du meilleur au
## moins bon pour les menus de l'atelier.

var model: ModelSpec
var quant: Quantization
var quality: float


func label() -> String:
	return "%s (%s) · qualité %.0f" % [model.name, quant.label, quality]


## Tous les cerveaux possibles pour ce corps, du meilleur au moins bon.
static func for_chassis(company: Company, chassis: RobotChassis) -> Array[RobotBrainChoice]:
	var result: Array[RobotBrainChoice] = []
	if chassis == null:
		return result
	for model: ModelSpec in company.all_models():
		var quant: Quantization = RobotBrain.best_quant(chassis, model, company.data)
		if quant == null:
			continue
		var choice: RobotBrainChoice = RobotBrainChoice.new()
		choice.model = model
		choice.quant = quant
		choice.quality = RobotBrain.quality(model, quant, company.data)
		result.append(choice)
	result.sort_custom(func(a: RobotBrainChoice, b: RobotBrainChoice) -> bool: return a.quality > b.quality)
	return result
