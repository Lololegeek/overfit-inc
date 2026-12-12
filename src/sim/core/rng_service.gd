class_name RngService
extends RefCounted
## Générateur aléatoire seedé de la simulation.
##
## Tout l'aléatoire de la simulation passe par ici : même seed + mêmes actions
## = même partie. L'état est sauvegardé pour reprendre la séquence exacte.
## Seed et état sont sérialisés en texte : un entier 64 bits ne survit pas à JSON.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value


func seed_value() -> int:
	return _rng.seed


## Flottant uniforme dans [0, 1].
func next_float() -> float:
	return _rng.randf()


## Flottant uniforme dans [from, to].
func next_float_range(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


## Entier uniforme dans [from, to], bornes incluses.
func next_int_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## Tirage gaussien.
func next_normal(mean: float, deviation: float) -> float:
	if deviation <= 0.0:
		return mean
	return _rng.randfn(mean, deviation)


## Vrai avec la probabilité `probability` (bornée à [0, 1]).
func chance(probability: float) -> bool:
	if probability <= 0.0:
		return false
	if probability >= 1.0:
		return true
	return _rng.randf() < probability


func to_dict() -> Dictionary:
	return {"seed": str(_rng.seed), "state": str(_rng.state)}


static func from_dict(data: Dictionary) -> RngService:
	var service: RngService = RngService.new(str(data.get("seed", "0")).to_int())
	service._rng.state = str(data.get("state", "0")).to_int()
	return service
