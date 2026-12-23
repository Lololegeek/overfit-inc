class_name StreetMarket
extends RefCounted
## État des achats dans la rue : un article par jour et par boutique, et les
## effets temporaires en cours (vitesse du labo, pannes).

const RNG_SALT: int = 0x57EE7

var rng: RngService
## Jour courant connu du marché (mis à jour à chaque achat et chaque soir).
var today: int = 0
var lab_bonus: float = 0.0
var lab_until_day: int = -1
var outage_factor_value: float = 1.0
var outage_until_day: int = -1
## Bêtises des robots (entretien acheté dans la rue) : facteur et dernier jour.
var robot_factor_value: float = 1.0
var robot_until_day: int = -1
## Dernier jour d'achat par article (« shop:item »).
var bought_day: Dictionary[String, int] = {}
var purchases: int = 0


static func create(seed_value: int) -> StreetMarket:
	var market: StreetMarket = StreetMarket.new()
	market.rng = RngService.new(seed_value ^ RNG_SALT)
	return market


## Multiplicateur de vitesse du labo dû aux achats de la rue.
func lab_factor() -> float:
	return 1.0 + lab_bonus if today <= lab_until_day else 1.0


## Multiplicateur de pannes dû aux achats de la rue (< 1 : moins de pannes).
func outage_factor() -> float:
	return outage_factor_value if today <= outage_until_day else 1.0


## Multiplicateur des bêtises des robots dû aux achats de la rue (< 1 : moins de bêtises).
func robot_factor() -> float:
	return robot_factor_value if today <= robot_until_day else 1.0


func can_buy(shop_id: StringName, item_id: StringName, day: int) -> bool:
	return int(bought_day.get(_key(shop_id, item_id), -1)) != day


func buy(company: Company, shop_id: StringName, item_id: StringName, day: int, tick: int) -> StreetOutcome:
	today = maxi(today, day)
	var shop: StreetShop = company.data.street.find_shop(shop_id)
	var item: StreetItem = shop.find_item(item_id) if shop != null else null
	if item == null:
		return StreetOutcome.refused("Cet article n'existe pas (ou plus).")
	if not can_buy(shop_id, item_id, day):
		return StreetOutcome.refused("Rupture de stock : revenez demain.")
	if item.effect == &"morale" and company.staff.employees.is_empty():
		return StreetOutcome.refused("Il faut une équipe à régaler. Pour l'instant, c'est vous et le serveur.")
	if item.effect == &"robot_care" and company.robots.units_total() == 0:
		return StreetOutcome.refused("Pas encore de robots à bichonner. Revenez quand l'atelier tourne.")
	if not company.sandbox and not company.ledger.can_afford(item.price_cents):
		return StreetOutcome.refused("Pas assez d'argent, même pour ici.")
	company.ledger.debit(item.price_cents, &"street", "%s : %s" % [shop.name, item.name], tick)
	bought_day[_key(shop_id, item_id)] = day
	purchases += 1
	var outcome: StreetOutcome = StreetOutcome.new()
	outcome.success = not rng.chance(item.fail_chance)
	if outcome.success:
		_apply(company, item, item.effect, item.value, day, tick, shop)
		outcome.text = Provider.pick_line(item.success_lines, rng)
	else:
		if item.fail_value != 0.0:
			_apply(company, item, item.fail_effect, item.fail_value, day, tick, shop)
		outcome.text = Provider.pick_line(item.fail_lines, rng)
	return outcome


func end_day(next_day: int) -> void:
	today = next_day


func _apply(company: Company, item: StreetItem, effect: StringName, amount: float, day: int, tick: int,
		shop: StreetShop) -> void:
	match effect:
		&"cash":
			var gain: int = roundi(amount * Provider.CENTS_PER_EURO)
			if gain > 0:
				company.ledger.credit(gain, &"street", "%s : %s (gain)" % [shop.name, item.name], tick)
		&"reputation":
			company.reputation.change(amount)
		&"hype":
			company.funding.add_hype(amount)
		&"morale":
			company.staff.morale.change(amount)
		&"lab_speed":
			lab_bonus = maxf(amount, lab_bonus if day <= lab_until_day else 0.0)
			lab_until_day = maxi(lab_until_day, day + item.days)
		&"outage":
			outage_factor_value = minf(amount, outage_factor_value if day <= outage_until_day else 1.0)
			outage_until_day = maxi(outage_until_day, day + item.days)
		&"robot_care":
			robot_factor_value = minf(amount, robot_factor_value if day <= robot_until_day else 1.0)
			robot_until_day = maxi(robot_until_day, day + item.days)


func to_dict() -> Dictionary:
	return {
		"rng": rng.to_dict(),
		"today": today,
		"lab_bonus": lab_bonus,
		"lab_until_day": lab_until_day,
		"outage_factor": outage_factor_value,
		"outage_until_day": outage_until_day,
		"robot_factor": robot_factor_value,
		"robot_until_day": robot_until_day,
		"bought_day": bought_day.duplicate(),
		"purchases": purchases,
	}


func load_dict(data: Dictionary) -> void:
	rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	today = SaveRead.int_of(data, "today", 0)
	lab_bonus = SaveRead.float_of(data, "lab_bonus", 0.0)
	lab_until_day = SaveRead.int_of(data, "lab_until_day", -1)
	outage_factor_value = SaveRead.float_of(data, "outage_factor", 1.0)
	outage_until_day = SaveRead.int_of(data, "outage_until_day", -1)
	robot_factor_value = SaveRead.float_of(data, "robot_factor", 1.0)
	robot_until_day = SaveRead.int_of(data, "robot_until_day", -1)
	purchases = SaveRead.int_of(data, "purchases", 0)
	bought_day.clear()
	var raw: Dictionary = SaveRead.dict(data, "bought_day")
	for key: Variant in raw:
		bought_day[str(key)] = int(raw[key])


static func _key(shop_id: StringName, item_id: StringName) -> String:
	return "%s:%s" % [shop_id, item_id]
