class_name NpcCompany
extends RefCounted
## État d'un concurrent dans la partie : ses modèles sortis et sa prochaine sortie.

var def: CompetitorDef
var models: Array[NpcModel] = []
var next_release_day: int = 0
var version: int = 1


func _init(definition: CompetitorDef) -> void:
	def = definition


## Dernier modèle sorti, qui est aussi le meilleur (les scores ne font que monter).
func latest() -> NpcModel:
	return models[models.size() - 1] if not models.is_empty() else null
