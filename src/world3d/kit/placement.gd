class_name Placement
extends RefCounted
## Pose d'un décor dans une pièce ou dans la rue : où, tourné de combien, de
## quelle teinte, et éventuellement répété en rangée (une allée de baies).

var prop_id: StringName
var position: Vector3
var rotation_y: float = 0.0
var tint: Color = Color(0, 0, 0, 0)
var scale: float = 1.0
var repeat_count: int = 1
var repeat_step: Vector3 = Vector3.ZERO


static func from_dict(data: Dictionary, context: String, reader: DataReader, props: PropCatalog) -> Placement:
	var placement: Placement = Placement.new()
	placement.prop_id = StringName(reader.read_string(data, "prop", context))
	if props != null and props.find(placement.prop_id) == null:
		reader.add_error(context, "décor inconnu « %s »" % placement.prop_id)
	placement.position = KitReader.vec3(data, "pos", context, reader)
	placement.rotation_y = reader.read_optional_float(data, "rot", context, 0.0, -360.0, 360.0)
	placement.tint = KitReader.color(data, "tint", context, reader, Color(0, 0, 0, 0))
	placement.scale = reader.read_optional_float(data, "scale", context, 1.0, 0.05, 50.0)
	if data.has("repeat"):
		var repeat: Vector3 = KitReader.vec3(data, "repeat", context, reader)
		placement.repeat_count = maxi(1, roundi(repeat.x))
		placement.repeat_step = Vector3(repeat.y, 0.0, repeat.z)
	return placement


## Positions de toutes les copies (une seule sans répétition).
func positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for index: int in repeat_count:
		result.append(position + repeat_step * float(index))
	return result
