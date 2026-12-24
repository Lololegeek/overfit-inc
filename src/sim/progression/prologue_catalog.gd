class_name PrologueCatalog
extends RefCounted
## Le prologue guidé d'une nouvelle partie (data/prologue.json) : les phrases
## de l'introduction, les étapes dans l'ordre et le mot de la fin.

const DEFAULT_PATH: String = "res://data/prologue.json"
const ROOT_KEY: String = "prologue"

var intro: PackedStringArray = []
var steps: Array[PrologueStep] = []
var outro_title: String
var outro_text: String
## Le même, dans le casque.
var outro_hand_text: String


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> PrologueCatalog:
	var data: Dictionary = DataReader.settings_root(path, ROOT_KEY, reader)
	var catalog: PrologueCatalog = PrologueCatalog.new()
	catalog.intro = reader.read_string_list(data, "intro", path)
	var ids: Dictionary[StringName, bool] = {}
	var records: Array[Dictionary] = reader.read_records(data, "steps", path)
	for i: int in records.size():
		var step: PrologueStep = PrologueStep.from_dict(records[i], "%s.steps[%d]" % [path, i], reader)
		if ids.has(step.id):
			reader.add_error(path, "étape en double « %s »" % step.id)
		ids[step.id] = true
		catalog.steps.append(step)
	catalog.outro_title = reader.read_string(data, "outro_title", path)
	catalog.outro_text = reader.read_string(data, "outro_text", path)
	catalog.outro_hand_text = reader.read_optional_string(data, "outro_hand_text", path, catalog.outro_text)
	if catalog.steps.is_empty():
		reader.add_error(path, "il faut au moins une étape")
	return catalog


func at(index: int) -> PrologueStep:
	return steps[index] if index >= 0 and index < steps.size() else null


func size() -> int:
	return steps.size()
