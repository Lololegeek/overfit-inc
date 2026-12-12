class_name CatalogIndex
extends RefCounted
## Index par identifiant partagé par les catalogues typés (GPU, modèles, benchs...).
## Conserve l'ordre du fichier et signale les identifiants en double ou vides.

var _items: Dictionary[StringName, RefCounted] = {}
var _order: Array[StringName] = []


func add(id: StringName, item: RefCounted, context: String, reader: DataReader) -> void:
	if id.is_empty():
		reader.add_error(context, "identifiant vide")
		return
	if _items.has(id):
		reader.add_error(context, "identifiant « %s » en double" % id)
		return
	_items[id] = item
	_order.append(id)


func find(id: StringName) -> RefCounted:
	return _items.get(id, null)


func has(id: StringName) -> bool:
	return _items.has(id)


## Éléments dans l'ordre du fichier.
func items() -> Array[RefCounted]:
	var result: Array[RefCounted] = []
	for id: StringName in _order:
		result.append(_items[id])
	return result


func ids() -> Array[StringName]:
	return _order.duplicate()


func size() -> int:
	return _order.size()
