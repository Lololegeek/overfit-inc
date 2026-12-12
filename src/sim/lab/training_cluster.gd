class_name TrainingCluster
extends RefCounted
## Grappe de calcul louée pour entraîner : son débit en PF-jours par jour, son
## prix, le palier qui la débloque et sa chance d'incident quotidien.

var id: StringName
var name: String
## Mémoire totale des GPU : elle borne la taille du modèle entraînable.
var memory_gb: float
var pf_days_per_day: float
var eur_per_day: float
var min_tier: int
var incident_chance_per_day: float
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TrainingCluster:
	var cluster: TrainingCluster = TrainingCluster.new()
	cluster.id = StringName(reader.read_string(data, "id", context))
	cluster.name = reader.read_string(data, "name", context)
	cluster.memory_gb = reader.read_float(data, "memory_gb", context, 1.0, 1e9)
	cluster.pf_days_per_day = reader.read_float(data, "pf_days_per_day", context, 0.001, 1e9)
	cluster.eur_per_day = reader.read_float(data, "eur_per_day", context, 0.0, 1e9)
	cluster.min_tier = reader.read_int(data, "min_tier", context, 0, 100)
	cluster.incident_chance_per_day = reader.read_float(data, "incident_chance_per_day", context, 0.0, 1.0)
	cluster.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	return cluster


func cents_per_day() -> int:
	return roundi(eur_per_day * EconomySettings.CENTS_PER_EURO)
