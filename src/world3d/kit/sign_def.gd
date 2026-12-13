class_name SignDef
extends RefCounted
## Texte posé dans le décor : enseigne, plaque, affiche, panneau absurde.

var text: String
var position: Vector3
var rotation_y: float = 0.0
var font_size: int = 64
var color: Color = Color.WHITE


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> SignDef:
	var sign_def: SignDef = SignDef.new()
	sign_def.text = reader.read_string(data, "text", context)
	sign_def.position = KitReader.vec3(data, "pos", context, reader)
	sign_def.rotation_y = reader.read_optional_float(data, "rot", context, 0.0, -360.0, 360.0)
	sign_def.font_size = roundi(reader.read_optional_float(data, "size", context, 64.0, 8.0, 512.0))
	sign_def.color = KitReader.color(data, "color", context, reader, Color.WHITE)
	return sign_def
