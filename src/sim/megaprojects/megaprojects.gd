class_name Megaprojects
extends RefCounted
## Mégaprojets achetés par l'entreprise et leurs effets permanents cumulés.

var owned: Array[StringName] = []


func owns(id: StringName) -> bool:
	return owned.has(id)


## Produit des multiplicateurs permanents de cet effet (1 sans mégaprojet).
func factor(settings: MegaprojectSettings, effect: StringName) -> float:
	var result: float = 1.0
	for id: StringName in owned:
		var project: MegaprojectDef = settings.find(id)
		if project != null:
			result *= project.factor(effect)
	return result


## Achète `id`. Renvoie l'erreur, ou "" si l'achat est fait.
func buy(company: Company, id: StringName, tick: int) -> String:
	var project: MegaprojectDef = company.data.megaprojects.find(id)
	if project == null:
		return "Ce mégaprojet n'existe pas (même dans vos rêves)."
	if owns(id):
		return "Vous avez déjà %s. Un seul suffit, même pour vous." % project.name
	if company.is_bankrupt():
		return "Une entreprise en faillite n'achète pas de fusée."
	if project.min_tier > company.tier.index:
		return "Réservé au palier « %s »." % company.data.tiers.at(project.min_tier).name
	if not company.sandbox and not company.ledger.can_afford(project.price_cents):
		return "Pas assez d'argent : il faut %s." % Money.format(project.price_cents)
	company.ledger.debit(project.price_cents, &"megaproject", "Mégaprojet : %s" % project.name, tick)
	owned.append(id)
	if project.effects.has(&"reputation"):
		company.reputation.change(project.effects[&"reputation"])
	if project.effects.has(&"hype"):
		company.funding.add_hype(project.effects[&"hype"])
	return ""


func to_dict() -> Dictionary:
	var ids: Array[String] = []
	for id: StringName in owned:
		ids.append(String(id))
	return {"owned": ids}


func load_dict(data: Dictionary, settings: MegaprojectSettings) -> void:
	owned.clear()
	for id: String in SaveRead.texts(data, "owned"):
		if settings.find(StringName(id)) != null and not owned.has(StringName(id)):
			owned.append(StringName(id))
