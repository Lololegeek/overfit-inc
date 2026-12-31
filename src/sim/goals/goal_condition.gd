class_name GoalCondition
extends RefCounted
## Ce qu'un objectif demande : un type de mesure et un seuil.
##
## Pour les rangs (bench_rank, season_rank), le seuil est le rang à atteindre ou
## mieux ; pour tout le reste, une valeur minimale.

const CONTRACTS_SIGNED: StringName = &"contracts_signed"
const CONTRACTS_COMPLETED: StringName = &"contracts_completed"
const DAYS: StringName = &"days"
const RENTALS: StringName = &"rentals"
const TIER: StringName = &"tier"
const REPUTATION: StringName = &"reputation"
const CASH_EUR: StringName = &"cash_eur"
const BENCH_RANK: StringName = &"bench_rank"
const SEASON_RANK: StringName = &"season_rank"
## Meilleur rang de fin de saison une fois en Bourse : la victoire se joue coté·e.
const LISTED_SEASON_RANK: StringName = &"listed_season_rank"
const TRAINED_MODELS: StringName = &"trained_models"
const STAFF_HIRED: StringName = &"staff_hired"
const SERVERS_BUILT: StringName = &"servers_built"
const FUNDING_ROUNDS: StringName = &"funding_rounds"
const PUBLIC: StringName = &"public"
const OUTAGES: StringName = &"outages"
const STAFF_FIRED: StringName = &"staff_fired"
const STREET_PURCHASES: StringName = &"street_purchases"
const MEGAPROJECTS: StringName = &"megaprojects"
const SITES: StringName = &"sites"
const HYPE: StringName = &"hype"
const FEED_POSTS: StringName = &"feed_posts"
const FEED_BACKFIRES: StringName = &"feed_backfires"
const PARTIES: StringName = &"parties"
## Moral de l'équipe (0 sans équipe).
const MORALE: StringName = &"morale"
## Mails de la saga Alibubba reçus.
const SAGA_MAILS: StringName = &"saga_mails"
## Overfit Inc. a été rachetée (1) ou non (0).
const SOLD: StringName = &"sold"
## Offres de rachat refusées.
const BUYOUTS_REFUSED: StringName = &"buyouts_refused"
## Défis de la semaine réussis.
const CHALLENGES: StringName = &"challenges"
## Robots fabriqués depuis le début, robots au travail, perdus dans la nature.
const ROBOTS_BUILT: StringName = &"robots_built"
const ROBOTS_WORKING: StringName = &"robots_working"
const ROBOTS_LOST: StringName = &"robots_lost"
const ROBOT_INCIDENTS: StringName = &"robot_incidents"
## Agents IA actifs, agents en YOLO avec la carte bancaire, bêtises d'agents.
const AGENTS: StringName = &"agents"
const YOLO_CARDS: StringName = &"yolo_cards"
const AGENT_INCIDENTS: StringName = &"agent_incidents"
## Abonnés aux assistants grand public, gadgets IA vendus, gadgets conçus.
const ASSISTANT_USERS: StringName = &"assistant_users"
const GADGETS_SOLD: StringName = &"gadgets_sold"
const GADGET_DESIGNS: StringName = &"gadget_designs"
## Étages ouverts du Gratte-Cloud, agences de robots ouvertes en ce moment.
const TOWER_FLOORS: StringName = &"tower_floors"
const AGENCIES: StringName = &"agencies"
const TYPES: Array[StringName] = [
	CONTRACTS_SIGNED, CONTRACTS_COMPLETED, DAYS, RENTALS, TIER, REPUTATION, CASH_EUR, BENCH_RANK, SEASON_RANK,
	TRAINED_MODELS, STAFF_HIRED, SERVERS_BUILT, FUNDING_ROUNDS, PUBLIC,
	OUTAGES, STAFF_FIRED, STREET_PURCHASES, MEGAPROJECTS, SITES, HYPE, FEED_POSTS, FEED_BACKFIRES,
	PARTIES, MORALE, SAGA_MAILS, SOLD, BUYOUTS_REFUSED, CHALLENGES, LISTED_SEASON_RANK,
	ROBOTS_BUILT, ROBOTS_WORKING, ROBOTS_LOST, ROBOT_INCIDENTS, AGENTS, YOLO_CARDS, AGENT_INCIDENTS,
	ASSISTANT_USERS, GADGETS_SOLD, GADGET_DESIGNS, TOWER_FLOORS, AGENCIES,
]

var type: StringName
var value: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> GoalCondition:
	var condition: GoalCondition = GoalCondition.new()
	condition.type = StringName(reader.read_string(data, "type", context))
	condition.value = reader.read_float(data, "value", context, 0.0)
	if not TYPES.has(condition.type):
		reader.add_error(context, "type d'objectif inconnu « %s »" % condition.type)
	return condition


func is_ranking() -> bool:
	return type == BENCH_RANK or type == SEASON_RANK or type == LISTED_SEASON_RANK


func is_met(company: Company) -> bool:
	var current: float = measure(company)
	if is_ranking():
		return current >= 1.0 and current <= value
	return current >= value


## Valeur actuelle de la mesure (rang 0 = pas classé).
func measure(company: Company) -> float:
	match type:
		CONTRACTS_SIGNED:
			return company.stats.contracts_signed
		CONTRACTS_COMPLETED:
			return company.stats.contracts_completed
		DAYS:
			return company.stats.days_played
		RENTALS:
			return company.rentals().size()
		TIER:
			return company.tier.index
		REPUTATION:
			return company.reputation.value()
		CASH_EUR:
			return company.ledger.balance_cents() / 100.0
		BENCH_RANK:
			return best_bench_rank(company)
		SEASON_RANK:
			return company.stats.best_season_rank
		LISTED_SEASON_RANK:
			return company.stats.best_listed_season_rank
		TRAINED_MODELS:
			return company.stats.trained_models
		STAFF_HIRED:
			return company.stats.staff_hired
		SERVERS_BUILT:
			return company.stats.servers_built
		FUNDING_ROUNDS:
			return company.funding.rounds_done()
		PUBLIC:
			return 1.0 if company.funding.is_public else 0.0
		OUTAGES:
			return company.stats.outages
		STAFF_FIRED:
			return company.stats.staff_fired
		STREET_PURCHASES:
			return company.street.purchases
		ROBOTS_BUILT, ROBOTS_WORKING, ROBOTS_LOST, ROBOT_INCIDENTS, AGENTS, YOLO_CARDS, AGENT_INCIDENTS, \
				ASSISTANT_USERS, GADGETS_SOLD, GADGET_DESIGNS:
			return MachineStats.measure(company, type)
		MEGAPROJECTS:
			return company.megaprojects.owned.size()
		TOWER_FLOORS:
			return company.tower.height()
		AGENCIES:
			return company.robots.agencies.open.size()
		SITES:
			return company.infra.sites.size()
		HYPE:
			return company.funding.hype
		FEED_POSTS:
			return company.feed.published
		FEED_BACKFIRES:
			return company.feed.backfires
		PARTIES:
			return company.stats.parties_thrown
		MORALE:
			return company.staff.morale.value if not company.staff.employees.is_empty() else 0.0
		SAGA_MAILS:
			return company.saga.received
		SOLD:
			return 1.0 if company.acquisitions.sold else 0.0
		BUYOUTS_REFUSED:
			return company.acquisitions.refused
		CHALLENGES:
			return company.challenges.completed
	return 0.0


## « 2 / 3 », « rang actuel : 5e », « pas encore classé »…
func progress_text(company: Company) -> String:
	var current: float = measure(company)
	match type:
		BENCH_RANK:
			return "Meilleur rang actuel : %de sur un bench" % int(current) if current >= 1.0 else "Aucun modèle servi : pas classé"
		SEASON_RANK:
			return "Meilleur rang en fin de saison : %de" % int(current) if current >= 1.0 else "Pas encore classé en fin de saison"
		LISTED_SEASON_RANK:
			if current >= 1.0:
				return "Meilleur rang en fin de saison depuis la Bourse : %de (il faut finir %s)" % [int(current), "1er" if int(value) == 1 else "%de" % int(value)]
			return "Pas encore classé en fin de saison depuis l'entrée en Bourse"
		TIER:
			return "Palier actuel : %s" % company.data.tiers.at(int(current)).name
		REPUTATION:
			return "%.0f / %.0f" % [current, value]
		CASH_EUR:
			return "%s / %s" % [Money.format(int(current * 100.0)), Money.format(int(value * 100.0))]
		PUBLIC:
			return "Cotée en Bourse" if current >= 1.0 else "Pas encore cotée"
		SOLD:
			return "Rachetée" if current >= 1.0 else "Toujours indépendante"
	return "%d / %d" % [int(current), int(value)]


## Meilleur rang du joueur sur l'ensemble des benchs, ou 0.
static func best_bench_rank(company: Company) -> int:
	var best: int = 0
	for bench: BenchDef in company.data.benches.all():
		var rank: int = Leaderboard.player_rank(Leaderboard.for_bench(bench, company.market.rivals, company, company.data))
		if rank > 0 and (best == 0 or rank < best):
			best = rank
	return best
