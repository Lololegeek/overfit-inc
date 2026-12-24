class_name LevelDef
extends RefCounted
## Un niveau de l'entreprise (data/levels.json) : l'expérience qu'il faut, ce
## qu'il débloque, et l'objectif qui l'accorde d'office dès qu'il devient
## l'objectif en cours (l'appli dont il a besoin est alors toujours là).

## Numéro, à partir de 1.
var number: int = 1
var title: String
var text: String
var xp: int = 0
## Objectif qui donne ce niveau dès qu'il est l'objectif en cours, ou vide.
var goal: StringName = &""
## Applis (id de `OsApps`) et activités (`street`, `car`, `challenges`).
var unlocks: Array[StringName] = []


static func from_dict(data: Dictionary, number: int, context: String, reader: DataReader) -> LevelDef:
	var def: LevelDef = LevelDef.new()
	def.number = number
	def.title = reader.read_string(data, "title", context)
	def.text = reader.read_string(data, "text", context)
	def.xp = reader.read_int(data, "xp", context, 0, 1000000)
	def.goal = StringName(reader.read_optional_string(data, "goal", context, ""))
	var raw: Variant = data.get("unlocks", [])
	if not raw is Array:
		reader.add_error(context, "« unlocks » doit être une liste")
		return def
	for id: Variant in raw:
		def.unlocks.append(StringName(str(id)))
	return def
