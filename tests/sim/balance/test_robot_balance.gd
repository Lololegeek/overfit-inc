extends GutTest
## Équilibrage des robots : un joueur attentif qui tient son atelier en vit
## bien, sans que les robots remplacent l'entreprise ni donnent la victoire.

const BalanceBot: GDScript = preload("res://tests/sim/balance/balance_bot.gd")
const RobotBot: GDScript = preload("res://tests/sim/balance/robot_bot.gd")
const DAYS: int = 120
const MONTH: int = 30
const SEEDS: Array[int] = [11, 33]

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_an_attentive_workshop_is_worth_it() -> void:
	for seed_value: int in SEEDS:
		var company: Company = Company.create(_data, seed_value)
		var bot: RefCounted = BalanceBot.new()
		var robots: RefCounted = RobotBot.new()
		company.open_first_day(0)
		var won_day: int = -1
		for day: int in DAYS:
			bot.call("play_day", company, day, day * 1440 + 480)
			robots.call("play_day", company, day, day * 1440 + 500)
			if company.end_day(day, (day + 1) * 1440).victory and won_day < 0:
				won_day = day + 1
		var gain: int = 0
		for entry: Transaction in company.ledger.transactions():
			if entry.category == &"robots" and entry.tick >= (DAYS - MONTH) * 1440:
				gain += entry.amount_cents
		gut.p("seed %d : robots %s sur le dernier mois, première gamme au jour %d" % [seed_value, Money.format(gain), robots.get("first_day")])
		assert_false(company.is_bankrupt(), "seed %d" % seed_value)
		assert_between(int(robots.get("first_day")), 1, 60, "seed %d : l'atelier ouvre tôt" % seed_value)
		assert_between(gain, 500_000_00, 5_000_000_00, "seed %d : gain net des robots sur un mois" % seed_value)
		assert_eq(won_day, -1, "seed %d : pas de victoire avant quatre mois" % seed_value)
