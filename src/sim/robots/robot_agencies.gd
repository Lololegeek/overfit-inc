class_name RobotAgencies
extends RefCounted
## Agences de robots ouvertes hors de la rue. On n'en tient que quelques-unes à
## la fois : choisir ses villes, c'est choisir entre beaucoup de clients
## exigeants, des clients généreux et maladroits, ou un marché tranquille.

## Part du prix récupérée en fermant (le pas-de-porte, moins le pot de départ).
const CLOSE_SHARE: float = 0.25
## Ce que le niveau de l'entreprise débloque (data/levels.json).
const FEATURE: StringName = &"agencies"
const STORY_CHANCE: float = 0.12

var open: Array[StringName] = []


func is_open(id: StringName) -> bool:
	return open.has(id)


## Effet cumulé des agences ouvertes.
func effect(settings: RobotSettings, id: StringName) -> float:
	var multiplies: bool = AgencyDef.MULTIPLIERS.has(id)
	var total: float = 1.0 if multiplies else 0.0
	for agency_id: StringName in open:
		var agency: AgencyDef = settings.find_agency(agency_id)
		if agency != null:
			total = total * agency.value(id) if multiplies else total + agency.value(id)
	return total


func rent_cents(settings: RobotSettings) -> int:
	var total: int = 0
	for agency_id: StringName in open:
		var agency: AgencyDef = settings.find_agency(agency_id)
		total += agency.rent_cents if agency != null else 0
	return total


## Pourquoi on ne peut pas ouvrir cette agence, ou "".
func blocker(company: Company, id: StringName) -> String:
	var settings: RobotSettings = company.data.robots
	var agency: AgencyDef = settings.find_agency(id)
	if agency == null:
		return "Cette ville n'est pas sur la carte (le GPS non plus n'est pas d'accord)."
	if is_open(id):
		return "Vous avez déjà une agence à %s." % agency.name
	if company.is_bankrupt():
		return "Une entreprise en faillite n'ouvre pas d'agence, elle en ferme."
	if not CompanyLevel.has(company, FEATURE):
		return "Les agences arrivent au niveau %d." % company.data.levels.level_of(FEATURE)
	if agency.min_tier > company.tier.index:
		return "Réservé au palier « %s »." % company.data.tiers.at(agency.min_tier).name
	if open.size() >= settings.max_agencies:
		return "%d agences, c'est déjà beaucoup de réunions à distance. Fermez-en une d'abord." % settings.max_agencies
	if not company.sandbox and not company.ledger.can_afford(agency.price_cents):
		return "Pas assez d'argent : il faut %s." % Money.format(agency.price_cents)
	return ""


func open_agency(company: Company, id: StringName, tick: int) -> String:
	var error: String = blocker(company, id)
	if not error.is_empty():
		return error
	var agency: AgencyDef = company.data.robots.find_agency(id)
	company.ledger.debit(agency.price_cents, &"robots", "Agence de robots : %s" % agency.name, tick)
	company.stats.invested_cents += roundi(agency.price_cents * CLOSE_SHARE)
	open.append(id)
	return ""


func close_agency(company: Company, id: StringName, tick: int) -> String:
	if not is_open(id):
		return "Il n'y a pas d'agence à fermer ici."
	var agency: AgencyDef = company.data.robots.find_agency(id)
	open.erase(id)
	if agency != null:
		var refund: int = roundi(agency.price_cents * CLOSE_SHARE)
		company.ledger.credit(refund, &"robots", "Fermeture de l'agence : %s" % agency.name, tick)
		company.stats.invested_cents = maxi(0, company.stats.invested_cents - refund)
	return ""


## Loyers du soir, et parfois des nouvelles d'une ville.
func end_day(company: Company, tick: int, rng: RngService, report: DayReport) -> void:
	var settings: RobotSettings = company.data.robots
	var rent: int = rent_cents(settings)
	if rent > 0:
		company.ledger.debit(rent, &"robots", "Loyers des agences de robots", tick)
		report.add_expense(rent, "Agences de robots (%d) : %s" % [open.size(), Money.format_signed(-rent)])
	for agency_id: StringName in open:
		var agency: AgencyDef = settings.find_agency(agency_id)
		if agency != null and rng.chance(STORY_CHANCE):
			report.lines.append("Agence de %s : %s" % [agency.name, Provider.pick_line(agency.lines, rng)])


func to_dict() -> Dictionary:
	return {"open": open.map(func(id: StringName) -> String: return String(id))}


func load_dict(data: Dictionary) -> void:
	open.clear()
	for id: String in SaveRead.texts(data, "open"):
		if not open.has(StringName(id)):
			open.append(StringName(id))
