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


## Intervalle obligatoire [min, max] (deux nombres, min <= max), borné à [lower, upper].
func read_range(data: Dictionary, key: String, context: String,
		lower: float = -INF, upper: float = INF) -> Vector2:
	var value: Variant = data.get(key)
	if not value is Array or (value as Array).size() != 2:
		add_error(context, "« %s » doit être une liste [min, max]" % key)
		return Vector2.ZERO
	var pair: Array = value
	if not (pair[0] is float or pair[0] is int) or not (pair[1] is float or pair[1] is int):
		add_error(context, "« %s » doit contenir deux nombres" % key)
		return Vector2.ZERO
	var result: Vector2 = Vector2(float(pair[0]), float(pair[1]))
	if result.x > result.y:
		add_error(context, "« %s » : le minimum dépasse le maximum" % key)
	if result.x < lower or result.y > upper:
		add_error(context, "« %s » = [%s, %s] hors de [%s, %s]" % [key, result.x, result.y, lower, upper])
	return result


## Liste obligatoire et non vide de textes non vides.
func read_string_list(data: Dictionary, key: String, context: String) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var value: Variant = data.get(key)
	if not value is Array or (value as Array).is_empty():
		add_error(context, "« %s » doit être une liste non vide" % key)
		return result
	for entry: Variant in value as Array:
		if entry is String and not (entry as String).is_empty():
			result.append(entry)
		else:
			add_error(context, "« %s » ne doit contenir que des textes non vides" % key)
	return result


## Liste obligatoire, non vide et croissante de nombres bornés à [min_value, max_value].
func read_number_list(data: Dictionary, key: String, context: String,
		min_value: float = -INF, max_value: float = INF) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	var value: Variant = data.get(key)
	if not value is Array or (value as Array).is_empty():
		add_error(context, "« %s » doit être une liste de nombres non vide" % key)
		return result
	for entry: Variant in value as Array:
		if not (entry is float or entry is int):
			add_error(context, "« %s » ne doit contenir que des nombres" % key)
			continue
		var number: float = float(entry)
		if number < min_value or number > max_value:
			add_error(context, "« %s » : %s hors de [%s, %s]" % [key, number, min_value, max_value])
		elif not result.is_empty() and number <= result[result.size() - 1]:
			add_error(context, "« %s » doit être croissante" % key)
		result.append(number)
	return result


## Liste obligatoire d'objets (elle peut être vide).
func read_records(data: Dictionary, key: String, context: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = data.get(key)
	if not raw is Array:
		add_error(context, "liste « %s » manquante" % key)
		return result
	for value: Variant in raw as Array:
		if value is Dictionary:
			result.append(value as Dictionary)
		else:
			add_error(context, "« %s » doit contenir des objets" % key)
	return result


## Objet racine `root_key` d'un fichier de réglages, ou {} (erreur notée).
static func settings_root(path: String, root_key: String, reader: DataReader) -> Dictionary:
	var root: Dictionary = JsonLoader.load_object(path, reader)
	var raw: Variant = root.get(root_key, {})
	if not raw is Dictionary:
		reader.add_error(path, "« %s » doit être un objet" % root_key)
		return {}
	return raw as Dictionary
