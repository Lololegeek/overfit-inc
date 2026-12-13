class_name RoofFallDef
extends RefCounted
## Réglages du gag des gens qui tombent des toits (data/people.json,
## « roof_falls ») : fréquence, distance au joueur, qui tombe et ce qu'ils
## crient avant de sauter et disent en se relevant.

var min_delay: float = 25.0
var max_delay: float = 70.0
var min_distance: float = 10.0
var max_distance: float = 40.0
## Chance que la chute vise la voiture garée quand elle est bien placée.
var car_chance: float = 0.3
var looks: Array[StringName] = []
var shouts: PackedStringArray = []
var lines: PackedStringArray = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RoofFallDef:
	var falls: RoofFallDef = RoofFallDef.new()
	falls.min_delay = reader.read_float(data, "min_delay", context, 3.0, 3600.0)
	falls.max_delay = reader.read_float(data, "max_delay", context, 3.0, 3600.0)
	if falls.max_delay < falls.min_delay:
		reader.add_error(context, "max_delay doit être au moins min_delay")
	falls.min_distance = reader.read_float(data, "min_distance", context, 2.0, 200.0)
	falls.max_distance = reader.read_float(data, "max_distance", context, 2.0, 200.0)
	if falls.max_distance <= falls.min_distance:
		reader.add_error(context, "max_distance doit dépasser min_distance")
	for id: String in reader.read_string_list(data, "looks", context):
		falls.looks.append(StringName(id))
	falls.shouts = reader.read_string_list(data, "shouts", context)
	falls.lines = reader.read_string_list(data, "lines", context)
	falls.car_chance = reader.read_optional_float(data, "car_chance", context, 0.3, 0.0, 1.0)
	if falls.looks.is_empty() or falls.shouts.is_empty() or falls.lines.is_empty():
		reader.add_error(context, "il faut des allures, des cris et des répliques")
	return falls
