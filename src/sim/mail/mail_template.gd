class_name MailTemplate
extends RefCounted
## Style des mails d'un type de client (data/mail.json) : formules, objets,
## introductions (« {request} » est remplacé par la demande) et post-scriptum.

var client_id: StringName
var from_domain: String
var greetings: PackedStringArray
var subjects: PackedStringArray
var intros: PackedStringArray
var ps_lines: PackedStringArray
var closings: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader, clients: ClientCatalog) -> MailTemplate:
	var template: MailTemplate = MailTemplate.new()
	template.client_id = StringName(reader.read_string(data, "client_id", context))
	if clients.find(template.client_id) == null:
		reader.add_error(context, "client inconnu « %s »" % template.client_id)
	template.from_domain = reader.read_string(data, "from_domain", context)
	template.greetings = reader.read_string_list(data, "greetings", context)
	template.subjects = reader.read_string_list(data, "subjects", context)
	template.intros = reader.read_string_list(data, "intros", context)
	template.ps_lines = reader.read_string_list(data, "ps_lines", context)
	template.closings = reader.read_string_list(data, "closings", context)
	return template
