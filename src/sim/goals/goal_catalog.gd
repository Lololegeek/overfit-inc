class_name GoalCatalog
extends RefCounted
## Les objectifs de la campagne, dans l'ordre (data/goals.json). Le dernier est
## la victoire.

const DEFAULT_PATH: String = "res://data/goals.json"
const ROOT_KEY: String = "goals"

var _goals: Array[GoalDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> GoalCatalog:
	var catalog: GoalCatalog = GoalCatalog.new()
	var index: CatalogIndex = CatalogIndex.new()
	var records: Array[Dictionary] = JsonLoader.load_records(path, ROOT_KEY, reader)
	for i: int in records.size():
		var context: String = "%s[%d]" % [path, i]
		var def: GoalDef = GoalDef.from_dict(records[i], context, reader)
		index.add(def.id, def, context, reader)
		var is_last: bool = i == records.size() - 1
		if def.victory != is_last:
			reader.add_error(context, "seul le dernier objectif doit être la victoire")
		catalog._goals.append(def)
	if catalog._goals.is_empty():
		reader.add_error(path, "il faut au moins un objectif")
	return catalog


## Objectif n° `index` (0 = le premier), ou null après le dernier.
func at(index: int) -> GoalDef:
	return _goals[index] if index >= 0 and index < _goals.size() else null


func all() -> Array[GoalDef]:
	return _goals.duplicate()


func size() -> int:
	return _goals.size()
