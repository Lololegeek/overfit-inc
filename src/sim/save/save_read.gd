class_name SaveRead
extends RefCounted
## Lecture tolérante d'une sauvegarde JSON : les nombres reviennent en float,
## les clés peuvent manquer. Chaque lecture a une valeur par défaut.


static func int_of(data: Dictionary, key: String, default: int = 0) -> int:
	var value: Variant = data.get(key, default)
	return int(value) if value is float or value is int else default


static func float_of(data: Dictionary, key: String, default: float = 0.0) -> float:
	var value: Variant = data.get(key, default)
	return float(value) if value is float or value is int else default


static func bool_of(data: Dictionary, key: String, default: bool = false) -> bool:
	var value: Variant = data.get(key, default)
	return value if value is bool else default


static func text(data: Dictionary, key: String, default: String = "") -> String:
	var value: Variant = data.get(key, default)
	return value if value is String else default


static func id(data: Dictionary, key: String) -> StringName:
	return StringName(text(data, key))


static func dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	return value if value is Dictionary else {}


static func dicts(data: Dictionary, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var value: Variant = data.get(key, [])
	if value is Array:
		for entry: Variant in value as Array:
			if entry is Dictionary:
				result.append(entry as Dictionary)
	return result


static func texts(data: Dictionary, key: String) -> Array[String]:
	var result: Array[String] = []
	var value: Variant = data.get(key, [])
	if value is Array:
		for entry: Variant in value as Array:
			if entry is String:
				result.append(entry as String)
	return result


## Liste de nombres (les autres valeurs sont ignorées).
static func floats(data: Dictionary, key: String) -> Array[float]:
	var result: Array[float] = []
	var value: Variant = data.get(key, [])
	if value is Array:
		for entry: Variant in value as Array:
			if entry is float or entry is int:
				result.append(float(entry))
	return result


static func scores(data: Dictionary, key: String) -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {}
	var raw: Dictionary = dict(data, key)
	for bench_id: Variant in raw:
		var value: Variant = raw[bench_id]
		if value is float or value is int:
			result[StringName(str(bench_id))] = float(value)
	return result


static func scores_to_dict(values: Dictionary[StringName, float]) -> Dictionary:
	var result: Dictionary = {}
	for key: StringName in values:
		result[String(key)] = values[key]
	return result
