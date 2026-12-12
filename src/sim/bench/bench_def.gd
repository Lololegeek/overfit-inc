class_name BenchDef
extends RefCounted
## Définition d'un benchmark (catalogue data/benches.json).
##
## Le score suit une sigmoïde de la perte du modèle : `midpoint_loss` est la perte
## qui donne un score à mi-chemin entre `floor` et `ceiling`, `loss_scale` règle
## la pente (plus petit = bench plus discriminant).

var id: StringName
var name: String
## Domaine évalué, croisé avec les points forts des modèles (ModelSpec.skills).
var category: StringName
var description: String
## Score obtenu au hasard (25 pour un QCM à 4 choix).
var floor: float
## Score maximal atteignable (les erreurs d'étiquetage empêchent d'atteindre 100).
var ceiling: float
var midpoint_loss: float
var loss_scale: float
## Écart-type du bruit d'une évaluation, en points.
var noise_stddev: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> BenchDef:
	var bench: BenchDef = BenchDef.new()
	bench.id = StringName(reader.read_string(data, "id", context))
	bench.name = reader.read_string(data, "name", context)
	bench.category = StringName(reader.read_string(data, "category", context))
	bench.description = reader.read_optional_string(data, "description", context)
	bench.floor = reader.read_float(data, "floor", context, 0.0, 100.0)
	bench.ceiling = reader.read_float(data, "ceiling", context, 0.0, 100.0)
	bench.midpoint_loss = reader.read_float(data, "midpoint_loss", context, 0.5, 10.0)
	bench.loss_scale = reader.read_float(data, "loss_scale", context, 0.001, 1.0)
	bench.noise_stddev = reader.read_optional_float(data, "noise_stddev", context, 0.5, 0.0, 20.0)
	if bench.ceiling <= bench.floor:
		reader.add_error(context, "le plafond doit dépasser le plancher")
	return bench
