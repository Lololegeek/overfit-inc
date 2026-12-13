class_name SagaSettings
extends RefCounted
## La saga Alibubba (data/saga.json) : son hébergeur, son personnage, et ses
## chapitres dans l'ordre.

const DEFAULT_PATH: String = "res://data/saga.json"
const ROOT_KEY: String = "saga"

var provider_id: StringName
var from_name: String
var from_address: String
var hire_name: String
var hire_role: StringName
var hire_quirk: StringName
var hire_salary_cents: int
var chapters: Array[SagaChapter] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> SagaSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> SagaSettings:
	var settings: SagaSettings = SagaSettings.new()
	settings.provider_id = StringName(reader.read_string(data, "provider_id", context))
	settings.from_name = reader.read_string(data, "from_name", context)
	settings.from_address = reader.read_string(data, "from_address", context)
	settings.hire_name = reader.read_string(data, "hire_name", context)
	settings.hire_role = StringName(reader.read_string(data, "hire_role", context))
	settings.hire_quirk = StringName(reader.read_string(data, "hire_quirk", context))
	settings.hire_salary_cents = roundi(reader.read_float(data, "hire_salary_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	for record: Dictionary in reader.read_records(data, "chapters", context):
		settings.chapters.append(SagaChapter.from_dict(record, "%s.chapters" % context, reader))
	return settings


func find_chapter(id: StringName) -> SagaChapter:
	for chapter: SagaChapter in chapters:
		if chapter.id == id:
			return chapter
	return null
