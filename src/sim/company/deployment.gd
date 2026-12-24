class_name Deployment
extends RefCounted
## Machine qui sert un modèle : un ou plusieurs GPU identiques, le modèle
## chargé et sa quantification. Plusieurs contrats peuvent la partager.
## Une machine louée (`rental`) est payée à l'hébergeur, électricité comprise.

## Consommation du reste de la machine (CPU, carte mère, disques), en watts.
const BASE_POWER_WATTS: float = 80.0
const HOURS_PER_DAY: float = 24.0

var id: StringName
var name: String
var gpu: GpuSpec
var gpu_count: int
var model_id: StringName = &""
var quant_id: StringName = &""
## Location chez un hébergeur, ou null pour le matériel du joueur.
var rental: Rental = null
## Lieu du matériel possédé (garage, entrepôt…), vide pour une location.
var site_id: StringName = &""
## Prix payé pour un serveur acheté (0 pour le PC du garage et les locations).
var purchase_cents: int = 0
## Risque de panne selon les composants et le soin du montage (1 : normal).
var fail_factor: float = 1.0
## Raison de la panne du jour (vide si la machine tourne). Posée pendant la
## clôture de la journée, avant le règlement des contrats.
var down_reason: String = ""


func _init(deployment_id: StringName, display_name: String, gpu_spec: GpuSpec, count: int) -> void:
	assert(count >= 1, "Un déploiement a au moins un GPU.")
	id = deployment_id
	name = display_name
	gpu = gpu_spec
	gpu_count = count


func is_serving() -> bool:
	return model_id != &"" and quant_id != &""


func is_rented() -> bool:
	return rental != null


## Serveur acheté et monté par le joueur (pas le PC de départ ni une location).
func is_bought() -> bool:
	return purchase_cents > 0 and not is_rented()


func is_down() -> bool:
	return not down_reason.is_empty()


func power_watts() -> float:
	return BASE_POWER_WATTS + gpu.power_watts * gpu_count


## Coût électrique d'une journée à pleine charge, en centimes (inclus dans le
## loyer d'une machine louée).
func electricity_cents_per_day(eur_per_kwh: float) -> int:
	if is_rented():
		return 0
	return roundi(power_watts() * HOURS_PER_DAY / 1000.0 * eur_per_kwh * EconomySettings.CENTS_PER_EURO)
