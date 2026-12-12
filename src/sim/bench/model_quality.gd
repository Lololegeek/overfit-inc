class_name ModelQuality
extends RefCounted
## Qualité intrinsèque d'un modèle, exprimée comme une perte (plus bas = meilleur).
## Loi d'échelle de type Chinchilla, documentée dans docs/FORMULES.md.


## Capacité effective en milliards de paramètres : un MoE vaut ses paramètres actifs
## plus une fraction de ses experts inactifs.
static func effective_params_b(model: ModelSpec, scaling: ScalingCoefficients) -> float:
	if not model.is_moe():
		return model.params_b
	return model.active_params_b + scaling.moe_expert_efficiency * (model.params_b - model.active_params_b)


## Données effectives en milliers de milliards de tokens (volume x qualité).
static func effective_training_tokens_t(model: ModelSpec) -> float:
	return model.training_tokens_t * model.data_quality


## Perte du modèle en précision complète.
static func base_loss(model: ModelSpec, scaling: ScalingCoefficients) -> float:
	var params: float = effective_params_b(model, scaling) * 1e9
	var tokens: float = effective_training_tokens_t(model) * 1e12
	return (scaling.irreducible_loss
		+ scaling.params_coefficient / pow(params, scaling.params_exponent)
		+ scaling.data_coefficient / pow(tokens, scaling.data_exponent))


## Perte du modèle une fois quantifié.
static func loss(model: ModelSpec, quant: Quantization, scaling: ScalingCoefficients) -> float:
	return base_loss(model, scaling) + quant.loss_penalty
