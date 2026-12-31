class_name Tower
extends RefCounted
## Le Gratte-Cloud de l'entreprise : les étages finis (un aménagement chacun),
## le chantier en cours, et ce que tout cela change. Les étages se font dans
## l'ordre, un chantier à la fois ; refaire un étage fini coûte une partie de
## son prix, et il ne sert à rien pendant les travaux.

## Ce que le niveau de l'entreprise débloque (data/levels.json).
const FEATURE: StringName = &"gratte_cloud"
const RNG_SALT: int = 0x70E4
## Chance que le chantier fasse parler de lui un soir donné.
const STORY_CHANCE: float = 0.4

## Aménagement de chaque étage fini, du rez-de-chaussée au sommet.
var floors: Array[StringName] = []
## Chantier en cours : étage (-1 : aucun), aménagement choisi et jour de livraison.
var site_floor: int = -1
var site_option: StringName = &""
var site_ready_day: int = -1
var spent_cents: int = 0
var rng: RngService


static func create(seed_value: int) -> Tower:
	var tower: Tower = Tower.new()
	tower.rng = RngService.new(seed_value ^ RNG_SALT)
	return tower


# --- Lecture ------------------------------------------------------------------

func height() -> int:
	return floors.size()


func is_building() -> bool:
	return site_floor >= 0


func is_complete(settings: TowerSettings) -> bool:
	return settings.size() > 0 and floors.size() >= settings.size()


## Aménagement d'un étage fini et ouvert (null : pas construit ou en travaux).
func option_at(settings: TowerSettings, index: int) -> TowerOptionDef:
	if index < 0 or index >= floors.size() or index >= settings.size() or index == site_floor:
		return null
	return settings.floors[index].find(floors[index])


## Produit des multiplicateurs des étages ouverts.
func factor(settings: TowerSettings, effect: StringName) -> float:
	var result: float = 1.0
	for index: int in floors.size():
		var option: TowerOptionDef = option_at(settings, index)
		if option != null:
			result *= option.factor(effect)
	return result


## Somme des gains (ou pertes) du soir des étages ouverts.
func daily(settings: TowerSettings, effect: StringName) -> float:
	var total: float = 0.0
	for index: int in floors.size():
		var option: TowerOptionDef = option_at(settings, index)
		if option != null:
			total += option.daily(effect)
	return total


func daily_income_cents(settings: TowerSettings) -> int:
	return maxi(0, _daily_cash_cents(settings))


func daily_charges_cents(settings: TowerSettings) -> int:
	return maxi(0, -_daily_cash_cents(settings))


func _daily_cash_cents(settings: TowerSettings) -> int:
	return roundi(daily(settings, &"cash_eur") * Provider.CENTS_PER_EURO)


## Prix pour mettre `option_id` à cet étage : neuf, ou réaménagé.
func price_cents(settings: TowerSettings, index: int) -> int:
	if index < 0 or index >= settings.size():
		return 0
	var full: int = settings.floors[index].price_cents
	return roundi(full * settings.refit_share) if index < floors.size() else full


## Pourquoi ce chantier ne peut pas démarrer, ou "".
func blocker(company: Company, index: int, option_id: StringName) -> String:
	var settings: TowerSettings = company.data.tower
	if index < 0 or index >= settings.size():
		return "Le permis de construire s'arrête là. Au-dessus, c'est le ciel, et il est déjà pris par OverLink."
	if index > floors.size():
		return "On construit de bas en haut. Kévin a essayé l'inverse, on n'en parle plus."
	var floor_def: TowerFloorDef = settings.floors[index]
	if floor_def.find(option_id) == null:
		return "Cet aménagement n'est pas prévu à cet étage."
	if index < floors.size() and floors[index] == option_id:
		return "C'est déjà ce qu'il y a à cet étage."
	if company.is_bankrupt():
		return "Une entreprise en faillite ne construit plus que des châteaux de cartes."
	if is_building():
		return "Un chantier à la fois : il n'y a qu'une grue, et elle est capricieuse."
	if not CompanyLevel.has(company, FEATURE) and height() == 0:
		return "Le terrain se libère au niveau %d." % company.data.levels.level_of(FEATURE)
	if floor_def.min_tier > company.tier.index:
		return "Réservé au palier « %s »." % company.data.tiers.at(floor_def.min_tier).name
	var price: int = price_cents(settings, index)
	if not company.sandbox and not company.ledger.can_afford(price):
		return "Pas assez d'argent : il faut %s." % Money.format(price)
	return ""


# --- Actions du joueur --------------------------------------------------------

## Lance le chantier d'un étage (le suivant, ou un étage fini à refaire).
func start(company: Company, index: int, option_id: StringName, day: int, tick: int) -> String:
	var error: String = blocker(company, index, option_id)
	if not error.is_empty():
		return error
	var settings: TowerSettings = company.data.tower
	var price: int = price_cents(settings, index)
	var option: TowerOptionDef = settings.floors[index].find(option_id)
	company.ledger.debit(price, &"tower", "Gratte-Cloud : %s" % option.name, tick)
	spent_cents += price
	company.stats.invested_cents += price
	site_ready_day = day + (settings.refit_days if index < floors.size() else settings.floors[index].build_days)
	site_floor = index
	site_option = option_id
	return ""


# --- Temps --------------------------------------------------------------------

func end_day(company: Company, day: int, tick: int, report: DayReport) -> void:
	var settings: TowerSettings = company.data.tower
	_daily_effects(company, settings, tick, report)
	if not is_building():
		return
	if day + 1 >= site_ready_day:
		_open(settings, report)
	elif rng.chance(STORY_CHANCE):
		report.lines.append("Gratte-Cloud : %s" % Provider.pick_line(settings.site_lines, rng))


func _daily_effects(company: Company, settings: TowerSettings, tick: int, report: DayReport) -> void:
	var cash: int = _daily_cash_cents(settings)
	if cash > 0:
		company.ledger.credit(cash, &"tower", "Recettes du Gratte-Cloud", tick)
		report.add_income(cash, "Gratte-Cloud : %s" % Money.format_signed(cash))
	elif cash < 0:
		company.ledger.debit(-cash, &"tower", "Charges du Gratte-Cloud", tick)
		report.add_expense(-cash, "Charges du Gratte-Cloud : %s" % Money.format_signed(cash))
	var fame: float = daily(settings, &"reputation")
	if fame != 0.0:
		company.reputation.change(fame)
	company.funding.add_hype(daily(settings, &"hype"))


func _open(settings: TowerSettings, report: DayReport) -> void:
	var option: TowerOptionDef = settings.floors[site_floor].find(site_option)
	if site_floor < floors.size():
		floors[site_floor] = site_option
	else:
		floors.append(site_option)
	site_floor = -1
	site_option = &""
	site_ready_day = -1
	report.tower_opened = option
	report.lines.append("Gratte-Cloud, « %s » ouvre ses portes. %s" % [option.name, option.built_line])


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"floors": floors.map(func(id: StringName) -> String: return String(id)), "site_floor": site_floor,
			"site_option": String(site_option), "site_ready_day": site_ready_day, "spent_cents": spent_cents,
			"rng": rng.to_dict()}


func load_dict(data: Dictionary, settings: TowerSettings) -> void:
	floors.clear()
	for id: String in SaveRead.texts(data, "floors"):
		if floors.size() >= settings.size() or settings.floors[floors.size()].find(StringName(id)) == null:
			break
		floors.append(StringName(id))
	site_floor = SaveRead.int_of(data, "site_floor", -1)
	site_option = SaveRead.id(data, "site_option")
	site_ready_day = SaveRead.int_of(data, "site_ready_day", -1)
	spent_cents = SaveRead.int_of(data, "spent_cents")
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	if site_floor > floors.size() or site_floor >= settings.size() or site_floor < 0 \
			or settings.floors[site_floor].find(site_option) == null:
		site_floor = -1
		site_option = &""
		site_ready_day = -1
