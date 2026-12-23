extends GutTest
## Équilibrage des produits grand public : le joueur automatique prudent qui
## vend aussi un assistant IA et des gadgets doit rester dans les clous. Ces
## produits rapportent, sans écraser les contrats ni faire gagner en deux mois.

const BalanceBot: GDScript = preload("res://tests/sim/balance/balance_bot.gd")
const ConsumerBot: GDScript = preload("res://tests/sim/balance/consumer_bot.gd")
const DAYS: int = 240
const SEEDS: Array[int] = [11, 22, 33]

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _play(seed_value: int) -> Dictionary:
	var company: Company = Company.create(_data, seed_value)
	var bot: RefCounted = BalanceBot.new()
	var consumer: RefCounted = ConsumerBot.new()
	company.open_first_day(0)
	var won_day: int = -1
	for day: int in DAYS:
		bot.call("play_day", company, day, day * 1440 + 480)
		if company.tier.index >= 1:
			consumer.call("play_day", company, day, day * 1440 + 500)
		var report: DayReport = company.end_day(day, (day + 1) * 1440)
		if report.victory and won_day < 0:
			won_day = day + 1
		if report.bankrupt or report.victory:
			break
	var totals: Dictionary[StringName, int] = {}
	for entry: Transaction in company.ledger.transactions():
		if entry.amount_cents > 0:
			totals[entry.category] = totals.get(entry.category, 0) + entry.amount_cents
	# Recettes d'exploitation : les contrats et les produits grand public
	# (les levées de fonds et les primes ne comptent pas).
	var consumer_income: int = totals.get(&"consumer", 0)
	var income: int = totals.get(&"contract", 0) + consumer_income
	gut.p("seed %d : %s, palier %d, abonnés %d, gadgets vendus %d, produits grand public %s sur %s de recettes (%.0f %%)%s" % [
		seed_value, Money.format(company.ledger.balance_cents()), company.tier.index, company.store.subscribers(),
		company.store.gadgets_sold(), Money.format(consumer_income), Money.format(income),
		100.0 * consumer_income / maxf(income, 1.0), (", gagné au jour %d" % won_day) if won_day > 0 else ""])
	return {"company": company, "share": float(consumer_income) / maxf(income, 1.0), "won_day": won_day}


func test_consumer_products_pay_without_breaking_the_game() -> void:
	for seed_value: int in SEEDS:
		var result: Dictionary = _play(seed_value)
		var company: Company = result["company"]
		assert_false(company.is_bankrupt(), "seed %d : pas de faillite" % seed_value)
		assert_gt(company.store.subscribers(), 0, "seed %d : l'assistant a des abonnés" % seed_value)
		assert_between(float(result["share"]), 0.1, 0.7, "seed %d : part des produits grand public" % seed_value)
		var won_day: int = result["won_day"]
		assert_true(won_day < 0 or won_day > 120, "seed %d : pas de victoire express (jour %d)" % [seed_value, won_day])
