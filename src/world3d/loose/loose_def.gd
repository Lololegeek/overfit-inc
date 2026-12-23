class_name LooseDef
extends RefCounted
## Objet libre du monde (data/loose_props.json) : un décor du catalogue qui
## tombe, roule, se fait pousser par la voiture et qu'on peut ramasser et lancer.

const SHAPES: Array[StringName] = [&"box", &"sphere"]

var prop: PropDef
## Nom affiché dans « Prendre … ».
var display_name: String
var position: Vector3
var rotation_y: float
var mass: float
var scale: float
var shape: StringName


static func from_dict(data: Dictionary, context: String, reader: DataReader, props: PropCatalog) -> LooseDef:
	var loose: LooseDef = LooseDef.new()
	var prop_id: StringName = StringName(reader.read_string(data, "prop", context))
	loose.prop = props.find(prop_id)
	if loose.prop == null:
		reader.add_error(context, "décor inconnu « %s »" % prop_id)
	loose.display_name = reader.read_string(data, "name", context)
	loose.position = KitReader.vec3(data, "pos", context, reader)
	loose.rotation_y = reader.read_optional_float(data, "rot", context, 0.0, -360.0, 360.0)
	loose.mass = reader.read_float(data, "mass", context, 0.1, 500.0)
	loose.scale = reader.read_optional_float(data, "scale", context, 1.0, 0.1, 10.0)
	loose.shape = StringName(reader.read_optional_string(data, "shape", context, "box"))
	if not SHAPES.has(loose.shape):
		reader.add_error(context, "forme de collision inconnue « %s »" % loose.shape)
	return loose
