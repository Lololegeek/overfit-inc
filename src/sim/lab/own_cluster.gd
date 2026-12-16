class_name OwnCluster
extends RefCounted
## Grappe formée par les serveurs achetés du joueur (data/training.json,
## « own_servers »). Elle réunit chaque jour les serveurs libres : achetés, en
## état de marche, sans contrat ni produit dessus. Pas de loyer : l'électricité
## de ces machines est déjà payée chaque soir avec le reste du matériel.

const ID: StringName = &"own_servers"

var name: String = "Vos serveurs"
## PF-jours produits par jour pour 1 TFLOPS FP16 (moins efficace qu'une grappe
## louée : pas de réseau dédié, des câbles achetés chez Kévin).
var pf_days_per_tflops: float = 0.02
var incident_chance_per_day: float = 0.04
var flavor_text: String = ""


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> OwnCluster:
	var own: OwnCluster = OwnCluster.new()
	own.name = reader.read_string(data, "name", context)
	own.pf_days_per_tflops = reader.read_float(data, "pf_days_per_tflops", context, 0.0001, 10.0)
	own.incident_chance_per_day = reader.read_float(data, "incident_chance_per_day", context, 0.0, 1.0)
	own.flavor_text = reader.read_optional_string(data, "flavor_text", context)
	return own


## Serveurs achetés disponibles pour le labo aujourd'hui.
static func free_servers(company: Company) -> Array[Deployment]:
	var result: Array[Deployment] = []
	for deployment: Deployment in company.bought_servers():
		if not deployment.is_down() and company.concurrent_on(deployment.id) == 0:
			result.append(deployment)
	return result


## Grappe du jour, ou null si aucun serveur acheté n'est libre.
func build(company: Company) -> TrainingCluster:
	var servers: Array[Deployment] = free_servers(company)
	if servers.is_empty():
		return null
	var memory: float = 0.0
	var tflops: float = 0.0
	var gpus: int = 0
	for deployment: Deployment in servers:
		memory += deployment.gpu.vram_gb * deployment.gpu_count
		tflops += deployment.gpu.fp16_tflops * deployment.gpu_count
		gpus += deployment.gpu_count
	var cluster: TrainingCluster = TrainingCluster.new()
	cluster.id = ID
	cluster.name = "%s (%d serveur%s, %d GPU)" % [name, servers.size(), "s" if servers.size() > 1 else "", gpus]
	cluster.memory_gb = memory
	cluster.pf_days_per_day = maxf(0.001, tflops * pf_days_per_tflops)
	cluster.eur_per_day = 0.0
	cluster.min_tier = 0
	cluster.incident_chance_per_day = incident_chance_per_day
	cluster.flavor_text = flavor_text
	return cluster
