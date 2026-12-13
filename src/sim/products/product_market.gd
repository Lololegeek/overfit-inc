class_name ProductMarket
extends RefCounted
## Formules de demande des produits vendus en direct (docs/FORMULES.md,
## « API et abonnements »). Fonctions pures.

## Bornes du facteur de prix : un prix ridicule n'attire pas une infinité de monde.
const MAX_PRICE_FACTOR: float = 3.0


## Qualité du modèle servi : score attendu moyen sur tous les benchs (0 sans modèle).
static func quality(model: ModelSpec, quant: Quantization, data: GameData) -> float:
	if model == null or quant == null:
		return 0.0
	var benches: Array[BenchDef] = data.benches.all()
	if benches.is_empty():
		return 0.0
	var total: float = 0.0
	for bench: BenchDef in benches:
		total += BenchScore.expected(model, quant, bench, data.scaling)
	return total / benches.size()


## Attrait de l'entreprise : de 0,25 (inconnue, sans hype) à 2,25 (star du moment).
static func appeal(reputation: float, hype: float) -> float:
	return (0.5 + clampf(reputation, 0.0, 100.0) / 100.0) * (0.5 + clampf(hype, 0.0, 100.0) / 100.0)


## Taille relative du marché selon le palier de l'entreprise.
static func tier_scale(tier_index: int, growth: float) -> float:
	return pow(1.0 + maxi(tier_index, 0), growth)


## Prix juste en centimes pour un modèle de cette qualité.
static func fair_price_cents(reference_cents: int, quality_value: float, settings: ProductSettings) -> float:
	return reference_cents * settings.quality_factor(quality_value)


## Plus le prix dépasse le prix juste, moins il vient de monde (et inversement, jusqu'à ×3).
static func price_factor(price_cents: int, fair_cents: float, elasticity: float) -> float:
	if price_cents <= 0:
		return MAX_PRICE_FACTOR
	return minf(pow(fair_cents / price_cents, elasticity), MAX_PRICE_FACTOR)


## Requêtes simultanées nécessaires pour servir `per_day` requêtes par jour.
static func slots_for(per_day: float, per_slot: int) -> int:
	if per_day <= 0.0:
		return 0
	return ceili(per_day / per_slot)


## Valeur suivante (ou précédente) d'une liste de paliers croissants.
static func step(steps: Array[int], current: int, direction: int) -> int:
	if steps.is_empty():
		return current
	if direction > 0:
		for value: int in steps:
			if value > current:
				return value
		return steps[steps.size() - 1]
	for i: int in range(steps.size() - 1, -1, -1):
		if steps[i] < current:
			return steps[i]
	return steps[0]
