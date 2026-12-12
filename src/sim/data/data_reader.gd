class_name DataReader
extends RefCounted
## Lecture validée de champs dans des données JSON.
##
## Les erreurs sont accumulées au lieu d'interrompre la lecture : un fichier de
## données invalide est signalé en entier, avec le contexte de chaque erreur
## (par exemple "res://data/gpus.json[3]"). C'est l'appelant qui décide quoi en faire.

var _errors: Array[String] = []


func errors() -> Array[String]:
	return _errors.duplicate()


func has_errors() -> bool:
	return not _errors.is_empty()


func add_error(context: String, message: String) -> void:
	_errors.append("%s : %s" % [context, message])


## Texte obligatoire et non vide.
func read_string(data: Dictionary, key: String, context: String) -> String:
	var value: Variant = data.get(key)
	if value is String and not (value as String).is_empty():
		return value
	add_error(context, "champ texte « %s » manquant ou vide" % key)
	return ""


func read_optional_string(data: Dictionary, key: String, context: String, default: String = "") -> String:
	if not data.has(key):
		return default
	var value: Variant = data[key]
	if value is String:
		return value
	add_error(context, "« %s » doit être un texte" % key)
	return default


## Nombre obligatoire, borné à [min_value, max_value].
func read_float(data: Dictionary, key: String, context: String,
		min_value: float = -INF, max_value: float = INF) -> float:
	var value: Variant = data.get(key)
	if not (value is float or value is int):
		add_error(context, "champ numérique « %s » manquant ou invalide" % key)
		return 0.0
	var number: float = float(value)
	if number < min_value or number > max_value:
		add_error(context, "« %s » = %s hors de [%s, %s]" % [key, number, min_value, max_value])
	return number


func read_optional_float(data: Dictionary, key: String, context: String, default: float,
		min_value: float = -INF, max_value: float = INF) -> float:
	if not data.has(key):
		return default
	return read_float(data, key, context, min_value, max_value)


## Entier obligatoire (un flottant JSON sans partie décimale est accepté).
func read_int(data: Dictionary, key: String, context: String,
		min_value: int = -9223372036854775807, max_value: int = 9223372036854775807) -> int:
	var value: Variant = data.get(key)
	if not (value is float or value is int) or float(value) != floor(float(value)):
		add_error(context, "champ entier « %s » manquant ou invalide" % key)
		return 0
	var number: int = int(value)
	if number < min_value or number > max_value:
		add_error(context, "« %s » = %d hors de [%d, %d]" % [key, number, min_value, max_value])
	return number


func read_optional_bool(data: Dictionary, key: String, context: String, default: bool) -> bool:
	if not data.has(key):
		return default
	var value: Variant = data[key]
	if value is bool:
		return value
	add_error(context, "« %s » doit être true ou false" % key)
	return default


## Objet optionnel { "clé": nombre }, par exemple des bonus par catégorie.
func read_optional_float_map(data: Dictionary, key: String, context: String) -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {}
	if not data.has(key):
		return result
	var value: Variant = data[key]
	if not value is Dictionary:
		add_error(context, "« %s » doit être un objet" % key)
		return result
	var map: Dictionary = value
	for entry_key: Variant in map:
		var entry: Variant = map[entry_key]
		if entry is float or entry is int:
			result[StringName(str(entry_key))] = float(entry)
		else:
			add_error(context, "« %s.%s » doit être un nombre" % [key, entry_key])
	return result
