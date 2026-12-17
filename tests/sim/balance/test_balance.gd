extends GutTest
## Équilibrage : un joueur automatique prudent doit survivre, grandir et
## approcher la victoire. Les relevés s'impriment dans le journal des tests.

const BalanceBot: GDScript = preload("res://tests/sim/balance/balance_bot.gd")
const DAYS: int = 360
const SEEDS: Array[int] = [11, 22, 33]

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _ranks(company: Company) -> Array[int]:
	var ranks: Array[int] = []
	for bench: BenchDef in _data.benches.all():
		ranks.append(Leaderboard.player_rank(Leaderboard.for_bench(bench, company.market.rivals, company, _data)))
	return ranks


func _play(seed_value: int) -> Company:
	var company: Company = Company.create(_data, seed_value)
	var bot: RefCounted = BalanceBot.new()
	company.open_first_day(0)
	for day: int in DAYS:
		bot.call("play_day", company, day, day * 1440 + 480)
		var report: DayReport = company.end_day(day, (day + 1) * 1440)
		if day % 30 == 29 or report.bankrupt or report.victory:
			gut.p("seed %d jour %d : %s, réputation %.1f, palier %d, %d contrats, %d serveurs, %d modèles, objectifs %d, rangs %s, levées %d%s" % [
				seed_value, day + 1, Money.format(company.ledger.balance_cents()), company.reputation.value(),
				company.tier.index, company.active_contracts().size(), company.rentals().size(),
				company.lab.models.size(), company.goals.completed, str(_ranks(company)),
				company.funding.rounds_done(), " (en Bourse)" if company.funding.is_public else ""])
		if day % 90 == 89:
			gut.p("  30 derniers jours : %s" % _breakdown(company, (day - 29) * 1440, (day + 2) * 1440))
		if report.days_in_red > 0 and seed_value == SEEDS[0]:
			gut.p("  jour %d : +%s -%s, %d SLA tenus, %d ratés, événements %s" % [day + 1, Money.format(report.income_cents),
				Money.format(report.expenses_cents), report.contracts_met, report.contracts_failed, str(report.events)])
			for line: String in report.lines.slice(0, 12):
				gut.p("    " + line)
		if report.bankrupt or report.victory:
			break
	for line: String in company.market.hall_of_fame:
		gut.p("  " + line)
	return company


## Montants par catégorie sur une période, pour lire d'où vient et où part l'argent.
func _breakdown(company: Company, from_tick: int, to_tick: int) -> String:
	var totals: Dictionary[StringName, int] = {}
	for entry: Transaction in company.ledger.transactions():
		if entry.tick >= from_tick and entry.tick < to_tick:
			totals[entry.category] = totals.get(entry.category, 0) + entry.amount_cents
	var parts: PackedStringArray = []
	for category: StringName in totals:
		parts.append("%s %s" % [category, Money.format(totals[category])])
	return ", ".join(parts)


func test_a_careful_player_survives_grows_and_climbs() -> void:
	for seed_value: int in SEEDS:
		var company: Company = _play(seed_value)
		assert_false(company.is_bankrupt(), "seed %d : pas de faillite" % seed_value)
		assert_gte(company.tier.index, 2, "seed %d : au moins Scale-up" % seed_value)
		assert_gte(company.stats.trained_models, 1, "seed %d : le labo sert" % seed_value)
		assert_gte(company.goals.completed, 8, "seed %d : la campagne avance" % seed_value)
		gut.p("seed %d : victoire %s" % [seed_value, ("jour %d" % (company.goals.won_day + 1)) if company.goals.won else "non"])
		assert_true(not company.goals.won or company.goals.won_day >= 150, "seed %d : gagner prend plus d'une saison et demie" % seed_value)

