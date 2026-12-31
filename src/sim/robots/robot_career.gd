class_name RobotCareer
extends RefCounted
## Le métier qui rentre : une gamme prend de l'expérience à chaque jour travaillé
## et monte en grade. Changer son cerveau ou son métier lui en fait oublier une
## partie : on hésite avant de flasher un modèle à peine meilleur.

const REFLASH_KEEP: float = 0.7
const NEW_JOB_KEEP: float = 0.4


static func index_at(settings: RobotSettings, days: int) -> int:
	var result: int = 0
	for index: int in settings.ranks.size():
		if days >= settings.ranks[index].days:
			result = index
	return result


static func rank(settings: RobotSettings, line: RobotLine) -> RobotRank:
	return settings.ranks[index_at(settings, line.experience)]


## Le grade suivant, ou null au sommet.
static func next_rank(settings: RobotSettings, line: RobotLine) -> RobotRank:
	var index: int = index_at(settings, line.experience) + 1
	return settings.ranks[index] if index < settings.ranks.size() else null


static func forget(line: RobotLine, keep: float) -> void:
	line.experience = floori(line.experience * keep)


## Une journée de plus. Renvoie le grade atteint ce soir-là, ou null.
static func work_day(settings: RobotSettings, line: RobotLine) -> RobotRank:
	var before: int = index_at(settings, line.experience)
	line.experience += 1
	var after: int = index_at(settings, line.experience)
	return settings.ranks[after] if after > before else null
