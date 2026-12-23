class_name AssistantPersona
extends RefCounted
## Caractère d'un assistant grand public : il attire plus ou moins de monde, et
## fait plus ou moins de bêtises.

var id: StringName
var name: String
var description: String
var appeal: float
var risk: float
## Phrases que l'assistant dit depuis la télé du garage quand on s'approche.
var tv_lines: PackedStringArray = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AssistantPersona:
	var persona: AssistantPersona = AssistantPersona.new()
	persona.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, persona.id]
	persona.name = reader.read_string(data, "name", own)
	persona.description = reader.read_string(data, "description", own)
	persona.appeal = reader.read_float(data, "appeal", own, 0.1, 5.0)
	persona.risk = reader.read_float(data, "risk", own, 0.0, 10.0)
	if data.has("tv_lines"):
		persona.tv_lines = reader.read_string_list(data, "tv_lines", own)
	return persona
