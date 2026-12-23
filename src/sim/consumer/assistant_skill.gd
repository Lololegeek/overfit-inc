class_name AssistantSkill
extends RefCounted
## Compétence d'un assistant grand public (agenda, achats, voix…) : elle attire
## du monde mais charge la machine, et apporte ses propres bêtises.

var id: StringName
var name: String
var description: String
## Bonus d'attrait (0,2 = +20 %).
var appeal: float
## Messages en plus par abonné (0,5 = +50 %).
var load: float
var incidents: Array[ConsumerIncident] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AssistantSkill:
	var skill: AssistantSkill = AssistantSkill.new()
	skill.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, skill.id]
	skill.name = reader.read_string(data, "name", own)
	skill.description = reader.read_string(data, "description", own)
	skill.appeal = reader.read_float(data, "appeal", own, 0.0, 5.0)
	skill.load = reader.read_float(data, "load", own, 0.0, 10.0)
	skill.incidents = ConsumerIncident.read_list(data, own, reader)
	return skill
