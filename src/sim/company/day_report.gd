class_name DayReport
extends RefCounted
## Bilan d'une journée : encaissements, dépenses, réputation et événements notables.

var day: int
var income_cents: int = 0
var expenses_cents: int = 0
var reputation_delta: float = 0.0
var new_offers: int = 0
var contracts_met: int = 0
var contracts_failed: int = 0
## Pannes de serveurs loués ce jour-là.
var outages: int = 0
## Jours passés dans le rouge (0 si la trésorerie est positive).
var days_in_red: int = 0
## Vrai le soir où l'entreprise fait faillite.
var bankrupt: bool = false
## Démissions dues au moral ce soir-là.
var staff_quits: int = 0
## Modèles sortis par les concurrents ce jour-là.
var releases: int = 0
## Rang du joueur au palmarès, le soir où une saison se termine (0 sinon ou non classé).
var season_rank: int = 0
## Événements déclenchés ce soir-là.
var events: Array[StringName] = []
## Index du palier atteint ce soir-là, ou -1.
var tier_reached: int = -1
## Étage du Gratte-Cloud livré ce soir-là, ou null.
var tower_opened: TowerOptionDef = null
## Objectifs validés ce soir-là.
var goals_completed: Array[GoalDef] = []
## Vrai le soir où le dernier objectif est atteint.
var victory: bool = false
## Lignes lisibles, dans l'ordre où elles se sont produites.
var lines: Array[String] = []


func net_cents() -> int:
	return income_cents - expenses_cents


## Résumé d'une ligne pour une notification : « +40 € · 2 SLA tenus, 1 raté · 3 nouvelles offres ».
func headline() -> String:
	var parts: PackedStringArray = [Money.format_signed(net_cents())]
	if contracts_met + contracts_failed > 0:
		parts.append("%d SLA tenu%s, %d raté%s" % [contracts_met, "s" if contracts_met > 1 else "",
				contracts_failed, "s" if contracts_failed > 1 else ""])
	if outages > 0:
		parts.append("%d panne%s" % [outages, "s" if outages > 1 else ""])
	if releases > 0:
		parts.append("%d sortie%s chez les concurrents" % [releases, "s" if releases > 1 else ""])
	if new_offers > 0:
		parts.append("%d nouvelle%s offre%s" % [new_offers, "s" if new_offers > 1 else "", "s" if new_offers > 1 else ""])
	return " · ".join(parts)


func add_income(cents: int, line: String) -> void:
	income_cents += cents
	lines.append(line)


func add_expense(cents: int, line: String) -> void:
	expenses_cents += cents
	lines.append(line)
