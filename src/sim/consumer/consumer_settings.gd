class_name ConsumerSettings
extends RefCounted
## Catalogue des produits grand public (data/consumer.json) : les assistants IA
## qu'on vend en abonnement et les gadgets IA qu'on fabrique pour les héberger.

const DEFAULT_PATH: String = "res://data/consumer.json"
const ROOT_KEY: String = "consumer"

var assistants: AssistantSettings = AssistantSettings.new()
var gadgets: GadgetSettings = GadgetSettings.new()


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> ConsumerSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ConsumerSettings:
	var settings: ConsumerSettings = ConsumerSettings.new()
	settings.assistants = AssistantSettings.from_dict(_section(data, "assistants", context, reader),
			context + ".assistants", reader)
	settings.gadgets = GadgetSettings.from_dict(_section(data, "gadgets", context, reader), context + ".gadgets", reader)
	return settings


static func _section(data: Dictionary, key: String, context: String, reader: DataReader) -> Dictionary:
	var raw: Variant = data.get(key)
	if raw is Dictionary:
		return raw as Dictionary
	reader.add_error(context, "section « %s » manquante" % key)
	return {}
