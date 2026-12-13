class_name TalkDef
extends RefCounted
## Objet du décor qu'on peut viser pour lire une réplique drôle (une statue,
## des pigeons, une poubelle en feu...).

var prompt: String
var position: Vector3
var size: Vector3
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TalkDef:
	var talk: TalkDef = TalkDef.new()
	talk.prompt = reader.read_string(data, "prompt", context)
	talk.position = KitReader.vec3(data, "pos", context, reader)
	talk.size = KitReader.vec3(data, "size", context, reader, Vector3.ONE, false)
	talk.lines = reader.read_string_list(data, "lines", context)
	return talk
