class_name PropPart
extends RefCounted
## Une pièce d'un décor : une forme simple (boîte, cylindre, cône, sphère),
## sa taille, sa place, sa couleur. Une pièce « paint » prend la teinte choisie
## à la pose (couleur d'une voiture, d'une enseigne...).

const SHAPES: Array[StringName] = [&"box", &"cylinder", &"cone", &"sphere"]
const PAINT: String = "paint"

var shape: StringName
## Boîte : dimensions. Cylindre et cône : x = diamètre, y = hauteur.
## Sphère : x = diamètre.
var size: Vector3
var position: Vector3
var rotation_degrees: Vector3
var color: Color
var paint: bool = false
## Énergie d'émission (0 : la pièce n'éclaire pas).
var emission: float = 0.0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PropPart:
	var part: PropPart = PropPart.new()
	part.shape = StringName(reader.read_optional_string(data, "shape", context, "box"))
	if not SHAPES.has(part.shape):
		reader.add_error(context, "forme inconnue « %s »" % part.shape)
	part.size = KitReader.vec3(data, "size", context, reader, Vector3.ONE)
	if part.size.x <= 0.0 or part.size.y <= 0.0 or part.size.z <= 0.0:
		reader.add_error(context, "une pièce doit avoir une taille positive")
	part.position = KitReader.vec3(data, "pos", context, reader, Vector3.ZERO, false)
	part.rotation_degrees = KitReader.vec3(data, "rot", context, reader, Vector3.ZERO, false)
	part.paint = data.get("color") == PAINT
	if not part.paint:
		part.color = KitReader.color(data, "color", context, reader, Color(0.7, 0.7, 0.7))
	part.emission = reader.read_optional_float(data, "emit", context, 0.0, 0.0, 20.0)
	return part


## Boîte englobante approximative de la pièce (sans tenir compte de la rotation).
func bounds() -> AABB:
	var extent: Vector3 = size
	if shape != &"box":
		extent = Vector3(size.x, size.y if shape != &"sphere" else size.x, size.x)
	return AABB(position - extent * 0.5, extent)
