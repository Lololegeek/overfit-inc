class_name EventDef
extends RefCounted
## Événement décrit dans data/events.json : sa probabilité, son effet et les
## phrases qui l'annoncent.

const EFFECTS: Array[StringName] = [&"home_outage", &"provider_outage", &"offers_multiplier",
		&"rent_multiplier", &"rival_penalty", &"reputation", &"cash", &"pay_multiplier",
		&"electricity_multiplier", &"rival_boost", &"morale"]
## Effets qui demandent une équipe (sinon l'événement ne tombe pas).
const TEAM_EFFECTS: Array[StringName] = [&"morale"]
## Effets qui frappent le jour même ; les autres comptent à partir du lendemain.
const SAME_DAY_EFFECTS: Array[StringName] = [&"home_outage", &"provider_outage"]

var id: StringName
var name: String
var chance_per_day: float
var min_day: int
var effect: StringName
## Hébergeur ou concurrent visé, selon l'effet.
var target: StringName
var value: float
var days: int
var lines: PackedStringArray
## Ce que l'entreprise doit déjà avoir pour que l'événement tombe (des robots
## pour une fugue de robot), ou null.
var requires: GoalCondition = null


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> EventDef:
	var def: EventDef = EventDef.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.name = reader.read_string(data, "name", context)
	def.chance_per_day = reader.read_float(data, "chance_per_day", context, 0.0, 1.0)
	def.min_day = reader.read_int(data, "min_day", context, 0, 3650)
	def.effect = StringName(reader.read_string(data, "effect", context))
	if not def.effect in EFFECTS:
		reader.add_error(context, "effet inconnu « %s »" % def.effect)
	def.target = StringName(reader.read_optional_string(data, "target", context))
	def.value = reader.read_float(data, "value", context, -100000.0, 100000.0)
	def.days = reader.read_int(data, "days", context, 1, 365)
	def.lines = reader.read_string_list(data, "lines", context)
	var raw_requires: Variant = data.get("requires")
	if raw_requires is Dictionary:
		def.requires = GoalCondition.from_dict(raw_requires, context + ".requires", reader)
	return def


## Vrai si l'entreprise a ce qu'il faut pour que l'événement la concerne.
func fits(company: Company) -> bool:
	if needs_team() and company.staff.employees.is_empty():
		return false
	return requires == null or requires.is_met(company)


func needs_team() -> bool:
	return effect in TEAM_EFFECTS


func is_same_day() -> bool:
	return effect in SAME_DAY_EFFECTS
