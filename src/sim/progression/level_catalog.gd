class_name LevelCatalog
extends RefCounted
## Les niveaux de l'entreprise et l'expérience que rapporte chaque action
## (data/levels.json). Le niveau 1 commence à 0 point.

const DEFAULT_PATH: String = "res://data/levels.json"
const ROOT_KEY: String = "levels"
const XP_KEYS: Array[String] = ["contract_signed", "contract_completed", "day_played", "goal_base",
		"goal_step", "achievement", "challenge_won"]

## Points par action (clés de `XP_KEYS`).
var xp: Dictionary[StringName, int] = {}
## Ce qui est là dès le niveau 1.
var start: Array[StringName] = []
var _levels: Array[LevelDef] = []
var _level_of: Dictionary[StringName, int] = {}


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> LevelCatalog:
	var data: Dictionary = DataReader.settings_root(path, ROOT_KEY, reader)
	var catalog: LevelCatalog = LevelCatalog.new()
	var raw_xp: Variant = data.get("xp", {})
	var xp_data: Dictionary = raw_xp if raw_xp is Dictionary else {}
	for key: String in XP_KEYS:
		catalog.xp[StringName(key)] = reader.read_int(xp_data, key, path + ".xp", 0, 10000)
	for id: String in reader.read_string_list(data, "start", path):
		catalog.start.append(StringName(id))
	var records: Array[Dictionary] = reader.read_records(data, "list", path)
	for i: int in records.size():
		var context: String = "%s.list[%d]" % [path, i]
		var def: LevelDef = LevelDef.from_dict(records[i], i + 1, context, reader)
		if i == 0 and def.xp != 0:
			reader.add_error(context, "le niveau 1 doit commencer à 0 point")
		if i > 0 and def.xp <= catalog._levels[i - 1].xp:
			reader.add_error(context, "les seuils des niveaux doivent être croissants")
		for feature: StringName in def.unlocks:
			if catalog._level_of.has(feature) or catalog.start.has(feature):
				reader.add_error(context, "« %s » est débloqué deux fois" % feature)
			catalog._level_of[feature] = def.number
		catalog._levels.append(def)
	if catalog._levels.is_empty():
		reader.add_error(path, "il faut au moins un niveau")
	return catalog


## Niveau n° `number` (à partir de 1), borné au premier et au dernier.
func at(number: int) -> LevelDef:
	return _levels[clampi(number - 1, 0, _levels.size() - 1)]


func all() -> Array[LevelDef]:
	return _levels.duplicate()


func size() -> int:
	return _levels.size()


## Niveau qui débloque `feature` : 1 si elle est là dès le début ou si aucun
## niveau n'en parle (rien n'est caché par erreur).
func level_of(feature: StringName) -> int:
	return _level_of.get(feature, 1)


func is_gated(feature: StringName) -> bool:
	return _level_of.has(feature)
