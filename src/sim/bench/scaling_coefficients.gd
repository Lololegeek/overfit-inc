class_name ScalingCoefficients
extends RefCounted
## Coefficients de la loi d'échelle (data/scaling_coefficients.json).
## Valeurs par défaut : ajustement publié de Chinchilla (Hoffmann et al., 2022),
## perte = E + A / N^alpha + B / D^beta, N en paramètres et D en tokens.

const DEFAULT_PATH: String = "res://data/scaling_coefficients.json"

## Perte irréductible (E) : même un modèle infini ne fait pas mieux.
var irreducible_loss: float = 1.69
var params_coefficient: float = 406.4
var params_exponent: float = 0.34
var data_coefficient: float = 410.7
var data_exponent: float = 0.28
## Part des experts inactifs d'un MoE qui compte comme capacité effective.
var moe_expert_efficiency: float = 0.25


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> ScalingCoefficients:
	return from_dict(JsonLoader.load_object(path, reader), path, reader)


## Les clés absentes gardent leur valeur par défaut.
static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ScalingCoefficients:
	var coeffs: ScalingCoefficients = ScalingCoefficients.new()
	coeffs.irreducible_loss = reader.read_optional_float(data, "irreducible_loss", context, coeffs.irreducible_loss, 0.0, 10.0)
	coeffs.params_coefficient = reader.read_optional_float(data, "params_coefficient", context, coeffs.params_coefficient, 0.0, 1e6)
	coeffs.params_exponent = reader.read_optional_float(data, "params_exponent", context, coeffs.params_exponent, 0.01, 2.0)
	coeffs.data_coefficient = reader.read_optional_float(data, "data_coefficient", context, coeffs.data_coefficient, 0.0, 1e6)
	coeffs.data_exponent = reader.read_optional_float(data, "data_exponent", context, coeffs.data_exponent, 0.01, 2.0)
	coeffs.moe_expert_efficiency = reader.read_optional_float(data, "moe_expert_efficiency", context, coeffs.moe_expert_efficiency, 0.0, 1.0)
	return coeffs
