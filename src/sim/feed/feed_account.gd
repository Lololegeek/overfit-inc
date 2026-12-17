class_name FeedAccount
extends RefCounted
## Compte parodique du réseau Pioupiou (data/pioupiou.json).

var id: StringName
var name: String
var handle: String
var color: Color


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FeedAccount:
	var account: FeedAccount = FeedAccount.new()
	account.id = StringName(reader.read_string(data, "id", context))
	account.name = reader.read_string(data, "name", context)
	account.handle = reader.read_string(data, "handle", context)
	var hex: String = reader.read_optional_string(data, "color", context, "#ffffff")
	if not Color.html_is_valid(hex):
		reader.add_error(context, "couleur invalide « %s »" % hex)
		hex = "#ffffff"
	account.color = Color.html(hex)
	return account
