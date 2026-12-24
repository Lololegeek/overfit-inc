class_name CompanyLevel
extends RefCounted
## Le niveau de l'entreprise, déduit de ce qu'elle a déjà fait (contrats,
## objectifs, succès, défis, jours) : rien n'est sauvegardé, une ancienne partie
## retrouve donc d'elle-même le niveau de ses exploits. Un objectif qui devient
## l'objectif en cours accorde aussi d'office son niveau (`LevelDef.goal`).
## Le mode Sandbox et une partie sans objectifs ont tout.

static func xp(company: Company) -> int:
	if company == null or company.data == null or company.data.levels == null:
		return 0
	var rates: Dictionary[StringName, int] = company.data.levels.xp
	var total: int = company.stats.contracts_signed * rates[&"contract_signed"] \
			+ company.stats.contracts_completed * rates[&"contract_completed"] \
			+ company.stats.days_played * rates[&"day_played"] \
			+ company.achievements.unlocked.size() * rates[&"achievement"] \
			+ company.challenges.completed * rates[&"challenge_won"]
	for i: int in company.goals.completed:
		total += rates[&"goal_base"] + rates[&"goal_step"] * i
	return total


## Niveau atteint, de 1 au dernier.
static func level(company: Company) -> int:
	if company == null or company.data == null or company.data.levels == null:
		return 1
	var catalog: LevelCatalog = company.data.levels
	if everything(company):
		return catalog.size()
	var points: int = xp(company)
	var result: int = 1
	for def: LevelDef in catalog.all():
		if def.xp <= points or _goal_reached(company, def.goal):
			result = maxi(result, def.number)
	return result


## Points gagnés dans le niveau en cours et points qu'il faut pour le suivant
## (0 au dernier niveau).
static func progress(company: Company) -> Vector2i:
	var catalog: LevelCatalog = company.data.levels
	var current: int = level(company)
	if current >= catalog.size():
		return Vector2i.ZERO
	var points: int = xp(company)
	var floor_xp: int = mini(points, catalog.at(current).xp)
	var next_xp: int = catalog.at(current + 1).xp
	return Vector2i(maxi(0, points - floor_xp), maxi(1, next_xp - floor_xp))


## Applis et activités disponibles.
static func has(company: Company, feature: StringName) -> bool:
	if company == null or company.data == null or company.data.levels == null or everything(company):
		return true
	return level(company) >= company.data.levels.level_of(feature)


## Ce que débloque le niveau `number`.
static func unlocks_at(company: Company, number: int) -> Array[StringName]:
	return company.data.levels.at(number).unlocks.duplicate()


static func everything(company: Company) -> bool:
	return company.sandbox or not company.goals.enabled


static func _goal_reached(company: Company, goal_id: StringName) -> bool:
	if goal_id == &"":
		return false
	var goals: Array[GoalDef] = company.data.goals.all()
	for i: int in goals.size():
		if goals[i].id == goal_id:
			return company.goals.completed >= i
	return false
