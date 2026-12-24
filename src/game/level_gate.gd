class_name LevelGate
extends RefCounted
## Ce que le joueur ne peut pas encore faire dans le monde (sortir dans la rue,
## conduire) faute d'avoir le niveau, et la phrase qui dit comment y arriver.

## Action d'un objet du monde → activité qu'elle demande.
const ACTIONS: Dictionary[StringName, StringName] = {
	&"enter_street": LevelFeatures.STREET,
	&"drive_car": LevelFeatures.CAR,
}


## Vide si l'action est permise, sinon la phrase à afficher.
static func refusal(action: StringName, company: Company) -> String:
	if not ACTIONS.has(action):
		return ""
	return refusal_for(ACTIONS[action], company)


static func refusal_for(feature: StringName, company: Company) -> String:
	if company == null or CompanyLevel.has(company, feature):
		return ""
	var catalog: LevelCatalog = company.data.levels
	var number: int = catalog.level_of(feature)
	var text: String = "Pas encore : %s arrive au niveau %d." % [LevelFeatures.title(feature), number]
	var way: String = _goal_way(company, catalog.at(number))
	return text + (" " + way if not way.is_empty() else "")


## « Atteignez l'objectif « X » pour y arriver », si un objectif donne ce niveau.
static func _goal_way(company: Company, def: LevelDef) -> String:
	if def.goal == &"":
		return ""
	var goals: Array[GoalDef] = company.data.goals.all()
	for i: int in range(1, goals.size()):
		if goals[i].id == def.goal and company.goals.completed < i:
			return "Atteignez l'objectif « %s » pour y arriver." % goals[i - 1].title
	return ""
