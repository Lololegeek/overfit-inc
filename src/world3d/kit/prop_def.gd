class_name PropDef
extends RefCounted
## Décor 3D fait de pièces simples (data/props.json) : un bureau, un
## lampadaire, une machine à laver, un pigeon... Pensé pour le téléphone :
## quelques formes, des couleurs unies, pas de texture.

var id: StringName
## Le joueur bute dessus (une boîte de collision autour de l'objet).
var solid: bool = true
## Teinte par défaut des pièces « paint ».
var paint_color: Color = Color.WHITE
## Distance au-delà de laquelle l'objet n'est plus dessiné (0 : toujours).
var cull_distance: float = 0.0
var parts: Array[PropPart] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PropDef:
	var prop: PropDef = PropDef.new()
	prop.id = StringName(reader.read_string(data, "id", context))
	var part_context: String = "%s.%s" % [context, prop.id]
	prop.solid = reader.read_optional_bool(data, "solid", part_context, true)
	prop.paint_color = KitReader.color(data, "paint", part_context, reader, Color.WHITE)
	prop.cull_distance = reader.read_optional_float(data, "cull", part_context, 0.0, 0.0, 10_000.0)
	for record: Dictionary in reader.read_records(data, "parts", part_context):
		prop.parts.append(PropPart.from_dict(record, part_context, reader))
	if prop.parts.is_empty():
		reader.add_error(part_context, "un décor doit avoir au moins une pièce")
	return prop


func bounds() -> AABB:
	var box: AABB = parts[0].bounds() if not parts.is_empty() else AABB()
	for part: PropPart in parts:
		box = box.merge(part.bounds())
	return box
