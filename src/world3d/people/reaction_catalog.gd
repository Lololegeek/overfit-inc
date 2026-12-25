class_name ReactionCatalog
extends RefCounted
## Toutes les réactions (data/reactions.json), par famille (les gens, les
## robots) et par geste du joueur. Chaque geste a une ou plusieurs étapes : on
## monte d'une étape chaque fois qu'on insiste.

const DEFAULT_PATH: String = "res://data/reactions.json"
const ROOT_KEY: String = "reactions"
const PERSON: StringName = &"person"
const ROBOT: StringName = &"robot"
const FAMILIES: Array[StringName] = [PERSON, ROBOT]
## Ce que le joueur peut faire à quelqu'un ; `witness` : voir ça arriver à un autre.
const KINDS: Array[StringName] = [
	&"finger", &"thumbs_up", &"victory", &"horns", &"wave", &"touch", &"fist", &"slap", &"witness",
	&"head", &"nose",
]
## Une famille qui n'a pas ces gestes réagit comme à `touch`.
const OPTIONAL: Array[StringName] = [&"head", &"nose"]

var _steps: Dictionary[String, Array] = {}


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> ReactionCatalog:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ReactionCatalog:
	var catalog: ReactionCatalog = ReactionCatalog.new()
	for family: StringName in FAMILIES:
		var raw: Variant = data.get(String(family))
		if not raw is Dictionary:
			reader.add_error(context, "« %s » manquant" % family)
			continue
		var kinds: Dictionary = raw
		for kind: String in kinds:
			if not KINDS.has(StringName(kind)):
				reader.add_error(context, "geste inconnu « %s »" % kind)
		for kind: StringName in KINDS:
			if not kinds.has(String(kind)):
				if not OPTIONAL.has(kind):
					reader.add_error(context, "« %s » ne réagit pas à « %s »" % [family, kind])
				continue
			var own: String = "%s.%s" % [context, family]
			var steps: Array[ReactionDef] = []
			for record: Dictionary in reader.read_records(kinds, String(kind), own):
				steps.append(ReactionDef.from_dict(record, "%s.%s" % [own, kind], reader))
			if not steps.is_empty():
				catalog._steps["%s/%s" % [family, kind]] = steps
	return catalog


## La réaction à la `times`-ième fois (à partir de 0) ; la dernière étape se répète.
func find(family: StringName, kind: StringName, times: int) -> ReactionDef:
	var steps: Array = _steps.get("%s/%s" % [family, kind], [])
	if steps.is_empty():
		return find(family, &"touch", times) if OPTIONAL.has(kind) else null
	return steps[mini(times, steps.size() - 1)] as ReactionDef


func steps_of(family: StringName, kind: StringName) -> int:
	return (_steps.get("%s/%s" % [family, kind], []) as Array).size()
