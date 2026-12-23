class_name CompanyStats
extends RefCounted
## Compteurs de la partie qui servent aux objectifs.

var contracts_signed: int = 0
var contracts_completed: int = 0
## Meilleur rang au classement général en fin de saison (0 = jamais classé).
var best_season_rank: int = 0
## Meilleur rang en fin de saison, une fois l'entreprise en Bourse (0 = jamais).
var best_listed_season_rank: int = 0
## Jours clos depuis le début de la partie.
var days_played: int = 0
## Modèles maison terminés au labo.
var trained_models: int = 0
## Serveurs achetés et montés (même revendus depuis).
var servers_built: int = 0
## Personnes embauchées (même parties depuis).
var staff_hired: int = 0
## Pannes subies (serveurs loués et achetés).
var outages: int = 0
## Personnes licenciées.
var staff_fired: int = 0
## Fêtes d'équipe organisées.
var parties_thrown: int = 0
## Argent investi (labo, lieux, matériel, moins les reventes), en centimes.
## Investir ne fait pas reculer vers le palier suivant.
var invested_cents: int = 0
## Mails « astuce » déjà envoyés (`FeatureTips`).
var tips_sent: Array[String] = []


func record_season_rank(rank: int, listed: bool = false) -> void:
	if rank > 0 and (best_season_rank == 0 or rank < best_season_rank):
		best_season_rank = rank
	if listed and rank > 0 and (best_listed_season_rank == 0 or rank < best_listed_season_rank):
		best_listed_season_rank = rank


func to_dict() -> Dictionary:
	return {
		"contracts_signed": contracts_signed, "contracts_completed": contracts_completed,
		"best_season_rank": best_season_rank, "best_listed_season_rank": best_listed_season_rank, "days_played": days_played,
		"trained_models": trained_models, "servers_built": servers_built,
		"staff_hired": staff_hired, "outages": outages, "staff_fired": staff_fired,
		"parties_thrown": parties_thrown, "invested_cents": invested_cents, "tips_sent": tips_sent,
	}


static func from_dict(data: Dictionary) -> CompanyStats:
	var stats: CompanyStats = CompanyStats.new()
	stats.contracts_signed = SaveRead.int_of(data, "contracts_signed")
	stats.contracts_completed = SaveRead.int_of(data, "contracts_completed")
	stats.best_season_rank = SaveRead.int_of(data, "best_season_rank")
	stats.best_listed_season_rank = SaveRead.int_of(data, "best_listed_season_rank")
	stats.days_played = SaveRead.int_of(data, "days_played")
	stats.trained_models = SaveRead.int_of(data, "trained_models")
	stats.servers_built = SaveRead.int_of(data, "servers_built")
	stats.staff_hired = SaveRead.int_of(data, "staff_hired")
	stats.outages = SaveRead.int_of(data, "outages")
	stats.staff_fired = SaveRead.int_of(data, "staff_fired")
	stats.parties_thrown = SaveRead.int_of(data, "parties_thrown")
	stats.invested_cents = SaveRead.int_of(data, "invested_cents")
	stats.tips_sent = SaveRead.texts(data, "tips_sent")
	return stats
