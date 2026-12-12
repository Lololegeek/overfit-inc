class_name RackLayout
extends RefCounted
## Occupation d'une baie 42U : place des équipements de hauteur connue sur des U
## et calcule les U restés libres (à obturer). Logique pure, sans nœud 3D.

const RACK_UNITS: int = 42

var _occupied: Array[StringName] = []
var _starts: Dictionary[int, StringName] = {}


func _init() -> void:
	_occupied.resize(RACK_UNITS)
	_occupied.fill(&"")


## Place `kind` (haut de `height` U) à partir de l'U `start` (0 = tout en bas).
## Retourne une erreur lisible, ou une chaîne vide si le placement a réussi.
func place(start: int, kind: StringName, height: int) -> String:
	if height <= 0:
		return "Hauteur invalide pour %s : %d U" % [kind, height]
	if start < 0 or start + height > RACK_UNITS:
		return "%s dépasse de la baie (U %d à %d, max %d)" % [kind, start, start + height - 1, RACK_UNITS - 1]
	for u: int in range(start, start + height):
		if _occupied[u] != &"":
			return "%s chevauche %s à l'U %d" % [kind, _occupied[u], u]
	for u: int in range(start, start + height):
		_occupied[u] = kind
	_starts[start] = kind
	return ""


func kind_at(u: int) -> StringName:
	return _occupied[u]


func placements() -> Dictionary[int, StringName]:
	return _starts.duplicate()


func free_units() -> Array[int]:
	var result: Array[int] = []
	for u: int in range(RACK_UNITS):
		if _occupied[u] == &"":
			result.append(u)
	return result
