class_name AppUnlocks
extends RefCounted
## Quelles applis du PC sont sur le bureau. Au niveau 1, seules les applis du
## premier objectif y sont : les autres arrivent avec les niveaux de
## l'entreprise (`CompanyLevel`, data/levels.json), pour ne pas noyer un
## nouveau joueur sous vingt icônes. Tout est déduit de la partie, rien n'est
## sauvegardé : une ancienne sauvegarde retrouve aussi chaque appli dont elle
## se sert déjà. Le mode Sandbox et une partie sans objectifs montrent tout.

## Applis sur le bureau, dans l'ordre du catalogue.
static func unlocked(company: Company) -> Array[StringName]:
	var result: Array[StringName] = []
	for app: OsApp in OsApps.all():
		if is_unlocked(app.id, company):
			result.append(app.id)
	return result


static func is_unlocked(app_id: StringName, company: Company) -> bool:
	if company == null or CompanyLevel.has(company, app_id):
		return true
	return in_use(app_id, company)


## Niveau qui l'apporte, en une ligne (menu Démarrer, Objectifs), ou vide.
static func hint(app_id: StringName, company: Company) -> String:
	if company == null or company.data == null or not company.data.levels.is_gated(app_id):
		return ""
	var number: int = company.data.levels.level_of(app_id)
	return "Arrive au niveau %d (%s)." % [number, company.data.levels.at(number).title]


## L'activité de l'appli existe déjà dans la partie (sauvegarde ancienne,
## raccourci du garage…) : on ne cache jamais ce dont le joueur se sert.
static func in_use(app_id: StringName, company: Company) -> bool:
	match app_id:
		&"cloud_shop":
			return not company.rentals().is_empty()
		&"overfit_cloud":
			return company.products.api.online or company.products.chat.online
		&"linkedout":
			return company.staff.size() > 0
		&"matos":
			return not company.bought_servers().is_empty()
		&"monte_tout":
			return in_use(&"matos", company) or in_use(&"robofab", company) or not company.workshop.orders.is_empty()
		&"lab":
			return company.lab.is_busy() or not company.lab.models.is_empty()
		&"agentops":
			return not company.agents.agents.is_empty()
		&"persona":
			return not company.store.assistants.is_empty()
		&"bidule":
			return not company.store.gadgets.is_empty()
		&"robofab":
			return not company.robots.lines.is_empty()
		&"pitchr":
			return company.funding.rounds_done() > 0 or company.funding.is_public
		&"gratte_cloud":
			return company.tower.height() > 0 or company.tower.is_building()
		&"folies":
			return not company.megaprojects.owned.is_empty()
	return false
