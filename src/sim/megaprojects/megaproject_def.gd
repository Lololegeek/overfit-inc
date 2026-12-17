class_name MegaprojectDef
extends RefCounted
## Mégaprojet de fin de partie (data/megaprojects.json) : une dépense énorme
## qui donne un effet permanent. Effets : multiplicateurs permanents (pay,
## offers, electricity, outage, lab_speed) ou gains immédiats (reputation, hype).

const MULTIPLIERS: Array[StringName] = [&"pay", &"offers", &"electricity", &"outage", &"lab_speed"]
const ONE_SHOT: Array[StringName] = [&"reputation", &"hype"]

var id: StringName
var name: String
var description: String
var price_cents: int
## Indice du palier minimum (0 = garage).
var min_tier: int
var effects: Dictionary[StringName, float] = {}
var buy_lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> MegaprojectDef:
	var project: MegaprojectDef = MegaprojectDef.new()
	project.id = StringName(reader.read_string(data, "id", context))
	project.name = reader.read_string(data, "name", context)
	project.description = reader.read_string(data, "description", context)
	project.price_cents = roundi(reader.read_float(data, "price_eur", context, 1.0) * Provider.CENTS_PER_EURO)
	project.min_tier = reader.read_int(data, "min_tier", context, 0, 20)
	project.effects = reader.read_optional_float_map(data, "effects", context)
	if project.effects.is_empty():
		reader.add_error(context, "« effects » ne doit pas être vide")
	for effect: StringName in project.effects:
		if not MULTIPLIERS.has(effect) and not ONE_SHOT.has(effect):
			reader.add_error(context, "effet inconnu « %s »" % effect)
		elif MULTIPLIERS.has(effect) and project.effects[effect] <= 0.0:
			reader.add_error(context, "le multiplicateur « %s » doit être positif" % effect)
	project.buy_lines = reader.read_string_list(data, "buy_lines", context)
	return project


## Multiplicateur permanent de cet effet (1 s'il n'en a pas).
func factor(effect: StringName) -> float:
	return effects.get(effect, 1.0) if MULTIPLIERS.has(effect) else 1.0
