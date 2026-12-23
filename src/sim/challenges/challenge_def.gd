class_name ChallengeDef
extends RefCounted
## Un défi de la semaine (data/challenges.json) : faire grimper un compteur
## pendant 7 jours (mode « gain »), ou le garder bas (mode « cap »).

const GAIN: StringName = &"gain"
const CAP: StringName = &"cap"

var id: StringName
var title: String
var text: String
## Le type de compteur et le seuil (une hausse pour « gain », un maximum pour « cap »).
var condition: GoalCondition
var mode: StringName = GAIN
## Palier minimum pour tirer ce défi.
var min_tier: int = 0
## Le seuil grandit avec le palier (comme les montants des événements).
var scale_value: bool = false
## Ce que l'entreprise doit déjà avoir pour qu'on lui propose ce défi
## (un défi de robots attend la première gamme), ou null.
var requires: GoalCondition = null
var reward_cash_cents: int = 0
var reward_hype: float = 0.0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ChallengeDef:
	var def: ChallengeDef = ChallengeDef.new()
	def.id = StringName(reader.read_string(data, "id", context))
	def.title = reader.read_string(data, "title", context)
	def.text = reader.read_string(data, "text", context)
	var raw_condition: Variant = data.get("condition")
	if raw_condition is Dictionary:
		def.condition = GoalCondition.from_dict(raw_condition, context + ".condition", reader)
	else:
		reader.add_error(context, "« condition » manquante")
		def.condition = GoalCondition.new()
	var raw_requires: Variant = data.get("requires")
	if raw_requires is Dictionary:
		def.requires = GoalCondition.from_dict(raw_requires, context + ".requires", reader)
	def.mode = StringName(reader.read_optional_string(data, "mode", context, String(GAIN)))
	if def.mode != GAIN and def.mode != CAP:
		reader.add_error(context, "mode inconnu « %s » (gain ou cap)" % def.mode)
	def.min_tier = reader.read_int(data, "min_tier", context, 0, 10) if data.has("min_tier") else 0
	def.scale_value = reader.read_optional_bool(data, "scale_value", context, false)
	def.reward_cash_cents = roundi(reader.read_optional_float(data, "reward_eur", context, 0.0, 0.0) * Provider.CENTS_PER_EURO)
	def.reward_hype = reader.read_optional_float(data, "reward_hype", context, 0.0, 0.0, 100.0)
	return def


## Le défi peut-il être tiré pour cette entreprise ?
func fits(company: Company) -> bool:
	return requires == null or company == null or requires.is_met(company)


## Seuil à atteindre (ou à ne pas dépasser) avec ce multiplicateur de palier.
func target(scale: float) -> float:
	return condition.value * scale if scale_value else condition.value
