class_name FeedLine
extends RefCounted
## Modèle de post Pioupiou : un compte et un texte, où « {company} » devient
## le nom de l'entreprise du joueur.

var account_id: StringName
var text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FeedLine:
	var line: FeedLine = FeedLine.new()
	line.account_id = StringName(reader.read_string(data, "account", context))
	line.text = reader.read_string(data, "text", context)
	return line
