class_name MegaprojectSettings
extends RefCounted
## Catalogue des mégaprojets de fin de partie (data/megaprojects.json).

const DEFAULT_PATH: String = "res://data/megaprojects.json"
const ROOT_KEY: String = "megaprojects"

var projects: Array[MegaprojectDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> MegaprojectSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> MegaprojectSettings:
	var settings: MegaprojectSettings = MegaprojectSettings.new()
	var ids: Dictionary[StringName, bool] = {}
	for record: Dictionary in reader.read_records(data, "projects", context):
		var project: MegaprojectDef = MegaprojectDef.from_dict(record, "%s.projects" % context, reader)
		if ids.has(project.id):
			reader.add_error(context, "mégaprojet en double « %s »" % project.id)
		ids[project.id] = true
		settings.projects.append(project)
	return settings


func find(id: StringName) -> MegaprojectDef:
	for project: MegaprojectDef in projects:
		if project.id == id:
			return project
	return null
