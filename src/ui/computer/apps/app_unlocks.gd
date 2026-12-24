class_name AppUnlocks
extends RefCounted
## Quelles applis du PC sont sur le bureau. Au début, seules les applis du
## premier objectif y sont : les autres arrivent avec la progression (un
## objectif atteint ou un palier), pour ne pas noyer un nouveau joueur sous
## vingt icônes. Tout est déduit de la partie, rien n'est sauvegardé : une
## ancienne sauvegarde retrouve aussi chaque appli dont elle se sert déjà.
## Le mode Sandbox et une partie sans objectifs montrent tout.

## Appli → [palier qui la débloque, objectif qui la débloque dès qu'il devient
## l'objectif en cours]. Les applis absentes sont toujours là.
const RULES: Dictionary[StringName, Array] = {
	&"cloud_shop": [1, &"survive_week"],
	&"pioupiou": [1, &"survive_week"],
	&"overfit_cloud": [1, &"first_rental"],
	&"linkedout": [1, &"first_hire"],
	&"matos": [1, &"first_server"],
	&"lab": [1, &"first_model"],
	&"agentops": [1, &""],
	&"persona": [1, &""],
	&"leaderboard": [1, &"reputation_forty"],
	&"pitchr": [2, &"first_raise"],
	&"robofab": [2, &""],
	&"bidule": [2, &""],
	&"folies": [3, &""],
}
const TIER_NAMES: Array[String] = ["Garage", "Startup", "Scale-up", "Licorne en carton", "Hyperscaler"]


## Applis sur le bureau, dans l'ordre du catalogue.
static func unlocked(company: Company) -> Array[StringName]:
	var result: Array[StringName] = []
	for app: OsApp in OsApps.all():
		if is_unlocked(app.id, company):
			result.append(app.id)
	return result


static func is_unlocked(app_id: StringName, company: Company) -> bool:
	if not RULES.has(app_id) or company == null or company.sandbox or not company.goals.enabled:
		return true
	var rule: Array = RULES[app_id]
	if company.tier.index >= int(rule[0]) or _goal_reached(company, rule[1]) or in_use(app_id, company):
		return true
	return false


## Ce qu'il faut pour la débloquer, en une ligne (menu Démarrer).
static func hint(app_id: StringName, company: Company) -> String:
	if not RULES.has(app_id):
		return ""
	var rule: Array = RULES[app_id]
	var tier: int = int(rule[0])
	var goal: GoalDef = _goal(company, rule[1]) if company != null else null
	var tier_text: String = "palier %s" % TIER_NAMES[clampi(tier, 0, TIER_NAMES.size() - 1)]
	if goal == null:
		return "Arrive au %s." % tier_text
	return "Arrive avec l'objectif « %s » ou au %s." % [goal.title, tier_text]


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
		&"folies":
			return not company.megaprojects.owned.is_empty()
	return false


static func _goal_reached(company: Company, goal_id: StringName) -> bool:
	if goal_id == &"" or company.data == null:
		return false
	var goals: Array[GoalDef] = company.data.goals.all()
	for i: int in goals.size():
		if goals[i].id == goal_id:
			return company.goals.completed >= i
	return false


static func _goal(company: Company, goal_id: StringName) -> GoalDef:
	if goal_id == &"" or company.data == null:
		return null
	for goal: GoalDef in company.data.goals.all():
		if goal.id == goal_id:
			return goal
	return null
