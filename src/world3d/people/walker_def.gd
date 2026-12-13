class_name WalkerDef
extends RefCounted
## Réglages des passants de la rue (data/people.json, « walkers ») : combien,
## à quelle allure, qui, ce qu'ils disent quand on leur barre la route, et la
## place que prennent les décors du trottoir qu'ils contournent.

var count: int = 10
var min_speed: float = 1.0
var max_speed: float = 1.5
## Probabilité de s'arrêter, par seconde de marche.
var pause_rate: float = 0.04
var looks: Array[StringName] = []
var lines: PackedStringArray = []
## Demi-longueur (m) d'un décor du trottoir, par décor ; les autres prennent
## `default_obstacle`.
var obstacles: Dictionary[StringName, float] = {}
var default_obstacle: float = 0.45
## Livreurs au sprint (aucun si absent).
var courier: CourierDef = CourierDef.new()


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> WalkerDef:
	var walkers: WalkerDef = WalkerDef.new()
	walkers.count = reader.read_int(data, "count", context, 0, 60)
	walkers.min_speed = reader.read_float(data, "min_speed", context, 0.3, 4.0)
	walkers.max_speed = reader.read_float(data, "max_speed", context, 0.3, 4.0)
	if walkers.max_speed < walkers.min_speed:
		reader.add_error(context, "max_speed doit être au moins min_speed")
	walkers.pause_rate = reader.read_float(data, "pause_rate", context, 0.0, 1.0)
	for id: String in reader.read_string_list(data, "looks", context):
		walkers.looks.append(StringName(id))
	walkers.lines = reader.read_string_list(data, "lines", context)
	if walkers.looks.is_empty() or walkers.lines.is_empty():
		reader.add_error(context, "il faut des allures et des répliques")
	walkers.default_obstacle = reader.read_optional_float(data, "default_obstacle", context, 0.45, 0.0, 5.0)
	walkers.obstacles = reader.read_optional_float_map(data, "obstacles", context)
	if data.has("courier"):
		if data["courier"] is Dictionary:
			walkers.courier = CourierDef.from_dict(data["courier"], context + ".courier", reader)
		else:
			reader.add_error(context, "« courier » doit être un objet")
	return walkers


func obstacle_size(prop_id: StringName) -> float:
	return obstacles.get(prop_id, default_obstacle)
