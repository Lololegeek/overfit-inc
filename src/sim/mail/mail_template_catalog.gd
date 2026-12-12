class_name MailTemplateCatalog
extends RefCounted
## Styles de mail par type de client (data/mail.json).

const DEFAULT_PATH: String = "res://data/mail.json"
const ROOT_KEY: String = "client_mail"

var _index: CatalogIndex = CatalogIndex.new()


static func load_file(reader: DataReader, clients: ClientCatalog, path: String = DEFAULT_PATH) -> MailTemplateCatalog:
	var catalog: MailTemplateCatalog = MailTemplateCatalog.new()
	var records: Array[Dictionary] = JsonLoader.load_records(path, ROOT_KEY, reader)
	for i: int in records.size():
		var context: String = "%s[%d]" % [path, i]
		var template: MailTemplate = MailTemplate.from_dict(records[i], context, reader, clients)
		catalog._index.add(template.client_id, template, context, reader)
	for client: ClientProfile in clients.all():
		if catalog.find(client.id) == null:
			reader.add_error(path, "pas de style de mail pour le client « %s »" % client.id)
	return catalog


func find(client_id: StringName) -> MailTemplate:
	return _index.find(client_id) as MailTemplate


func size() -> int:
	return _index.size()
