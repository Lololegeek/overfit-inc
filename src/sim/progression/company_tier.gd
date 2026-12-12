class_name CompanyTier
extends RefCounted
## Palier atteint par l'entreprise. Il ne redescend jamais : on peut perdre
## l'argent, pas les galons.

var index: int = 0


func current(tiers: TierCatalog) -> TierDef:
	return tiers.at(index)


## Prochain palier, ou null au sommet.
func next(tiers: TierCatalog) -> TierDef:
	return tiers.at(index + 1) if index + 1 < tiers.size() else null


## Monte d'autant de paliers que la trésorerie le permet ; renvoie le nombre de paliers gagnés.
func check(balance_cents: int, tiers: TierCatalog, report: DayReport) -> int:
	var gained: int = 0
	while index + 1 < tiers.size() and balance_cents >= tiers.at(index + 1).min_cash_cents:
		index += 1
		gained += 1
		var tier: TierDef = tiers.at(index)
		report.lines.append("Nouveau palier : %s ! %s" % [tier.name, tier.unlock_text])
	report.tier_reached = index if gained > 0 else -1
	return gained
