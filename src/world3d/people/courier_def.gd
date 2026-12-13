class_name CourierDef
extends RefCounted
## Livreurs pressés de la rue (data/people.json, « walkers.courier ») : ils
## sprintent sur le trottoir sans jamais s'arrêter et crient en doublant le
## joueur.

var count: int = 0
var look: StringName = &""
var speed: float = 4.0
var shouts: PackedStringArray = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> CourierDef:
	var courier: CourierDef = CourierDef.new()
	courier.count = reader.read_int(data, "count", context, 0, 10)
	courier.look = StringName(reader.read_string(data, "look", context))
	courier.speed = reader.read_float(data, "speed", context, 1.5, 8.0)
	courier.shouts = reader.read_string_list(data, "shouts", context)
	if courier.shouts.is_empty():
		reader.add_error(context, "un livreur doit crier quelque chose")
	return courier
