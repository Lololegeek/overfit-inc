class_name Quantization
extends RefCounted
## Format de quantification des poids (catalogue data/quantizations.json).
## Moins de bits = moins de VRAM et une génération plus rapide, mais une perte de qualité.

var id: StringName
var label: String
## Bits moyens par poids, échelles de quantification comprises (Q4_K_M ≈ 4,8 bits).
var bits_per_weight: float
## Perte ajoutée à la perte du modèle (voir BenchScore). 0 = aucune dégradation.
var loss_penalty: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> Quantization:
	var quant: Quantization = Quantization.new()
	quant.id = StringName(reader.read_string(data, "id", context))
	quant.label = reader.read_string(data, "label", context)
	quant.bits_per_weight = reader.read_float(data, "bits_per_weight", context, 1.0, 32.0)
	quant.loss_penalty = reader.read_float(data, "loss_penalty", context, 0.0, 2.0)
	return quant


func bytes_per_weight() -> float:
	return bits_per_weight / 8.0
