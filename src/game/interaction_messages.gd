class_name InteractionMessages
extends RefCounted
## Répliques affichées quand le joueur interagit avec un objet sans action de
## gestion associée (encore). Une liste par action, tirée au hasard.

const LINES: Dictionary[StringName, Array] = {
	&"inspect_rack": [
		"Baie 42U : cinq équipements, trente-trois U vides. Elle a faim.",
		"Les ventilateurs font le bruit d'un avion qui hésite à décoller.",
		"Une LED orange clignote. Personne ne sait pourquoi. Personne n'ose demander.",
	],
	&"garage_door": [
		"Rouillée. Le propriétaire passera « la semaine prochaine », comme depuis trois mois.",
		"Elle ne s'ouvre pas. Au moins, la concurrence ne peut pas entrer non plus.",
	],
	&"front_door": [
		"Dehors, il pleut et la concurrence lève des milliards. On reste à l'intérieur.",
		"Le monde extérieur sortira en version 2.0.",
	],
	&"power_box": [
		"Disjoncteur 16 A. Une carte graphique de plus et tout le quartier s'éteint.",
		"Une étiquette manuscrite indique : « NE PAS TOUCHER (surtout toi) ».",
	],
}


static func pick(action: StringName, rng: RandomNumberGenerator) -> String:
	var lines: Array = LINES.get(action, [])
	if lines.is_empty():
		return ""
	return str(lines[rng.randi_range(0, lines.size() - 1)])
