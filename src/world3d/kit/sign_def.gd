class_name SignDef
extends RefCounted
## Texte posé dans le décor : enseigne, plaque, affiche, panneau absurde.

var text: String
var position: Vector3
var rotation_y: float = 0.0
var font_size: int = 64
var color: Color = Color.WHITE
## Panneau derrière le texte (taille nulle : texte seul, comme une enseigne peinte).
var panel_size: Vector2 = Vector2.ZERO
var panel_color: Color = Color(0.1, 0.1, 0.12)


func has_panel() -> bool:
	return panel_size.x > 0.0 and panel_size.y > 0.0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> SignDef:
	var sign_def: SignDef = SignDef.new()
	sign_def.text = reader.read_string(data, "text", context)
	sign_def.position = KitReader.vec3(data, "pos", context, reader)
	sign_def.rotation_y = reader.read_optional_float(data, "rot", context, 0.0, -360.0, 360.0)
	sign_def.font_size = roundi(reader.read_optional_float(data, "size", context, 64.0, 8.0, 512.0))
	sign_def.color = KitReader.color(data, "color", context, reader, Color.WHITE)
	if data.has("panel"):
		var panel: Array = data["panel"]
		sign_def.panel_size = Vector2(float(panel[0]), float(panel[1]))
		sign_def.panel_color = KitReader.color(data, "panel_color", context, reader, sign_def.panel_color)
	return sign_def
