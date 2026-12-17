class_name CareerSummary
extends RefCounted
## Bilan de fin de partie (victoire ou faillite) : le titre gagné et les
## chiffres qui racontent la partie, prêts à afficher.

var title: CareerTitle
## Chaque fait : {"caption": String, "value": String}.
var facts: Array[Dictionary] = []


static func of(company: Company) -> CareerSummary:
	var summary: CareerSummary = CareerSummary.new()
	summary.title = company.data.careers.title_for(company)
	var stats: CompanyStats = company.stats
	var rank: int = stats.best_season_rank
	summary._add("trésorerie", Money.format(company.ledger.balance_cents()))
	summary._add("réputation", "%.0f" % company.reputation.value())
	summary._add("contrats terminés", str(stats.contracts_completed))
	summary._add("modèles maison", str(stats.trained_models))
	summary._add("serveurs montés", str(stats.servers_built))
	summary._add("pannes subies", str(stats.outages))
	summary._add("trophées", "%d / %d" % [company.achievements.unlocked.size(), company.data.achievements.size()])
	summary._add("meilleur rang", "n°%d" % rank if rank > 0 else "jamais classé")
	return summary


func _add(caption: String, value: String) -> void:
	facts.append({"caption": caption, "value": value})
