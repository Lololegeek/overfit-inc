class_name SagaChapter
extends RefCounted
## Un épisode de la saga : un mail, quand il arrive, et les réponses possibles.

var id: StringName
## Expéditeur propre au chapitre (vide : celui de la saga).
var from_name: String
var from_address: String
var subject: String
var body: String
## Jour minimum de partie.
var min_day: int
## Jours minimum depuis le chapitre précédent.
var min_gap_days: int
## Le chapitre n'arrive que si ce drapeau est posé (vide : toujours).
var requires_flag: StringName
## Le chapitre est sauté si ce drapeau est posé.
var forbids_flag: StringName
var choices: Array[SagaChoice] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> SagaChapter:
	var chapter: SagaChapter = SagaChapter.new()
	chapter.id = StringName(reader.read_string(data, "id", context))
	var where: String = "%s.%s" % [context, chapter.id]
	chapter.from_name = reader.read_optional_string(data, "from_name", where)
	chapter.from_address = reader.read_optional_string(data, "from_address", where)
	chapter.subject = reader.read_string(data, "subject", where)
	chapter.body = reader.read_string(data, "body", where)
	chapter.min_day = reader.read_int(data, "min_day", where, 0, 10000) if data.has("min_day") else 0
	chapter.min_gap_days = reader.read_int(data, "min_gap_days", where, 0, 10000) if data.has("min_gap_days") else 0
	chapter.requires_flag = StringName(reader.read_optional_string(data, "requires_flag", where))
	chapter.forbids_flag = StringName(reader.read_optional_string(data, "forbids_flag", where))
	for record: Dictionary in reader.read_records(data, "choices", where):
		chapter.choices.append(SagaChoice.from_dict(record, where, reader))
	return chapter


func find_choice(choice_id: StringName) -> SagaChoice:
	for choice: SagaChoice in choices:
		if choice.id == choice_id:
			return choice
	return null
