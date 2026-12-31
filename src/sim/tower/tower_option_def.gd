class_name TowerOptionDef
extends RefCounted
## Aménagement possible d'un étage du Gratte-Cloud (data/tower.json). Chaque
## étage en propose plusieurs et n'en garde qu'un, avec ses avantages et ses
## inconvénients.

const MULTIPLIERS: Array[StringName] = [&"pay", &"offers", &"electricity", &"outage", &"lab_speed",
		&"robot_pay", &"robot_market", &"robot_price", &"robot_incidents"]
## Ce qui tombe (ou part) chaque soir.
const DAILY: Array[StringName] = [&"cash_eur", &"hype", &"reputation"]

var id: StringName
var name: String
var description: String
## Enseigne de l'étage, dans la rue.
var sign_text: String
## Allure de l'étage dans la rue (`TowerFloorModel`).
var look: StringName
var color: Color
var effects: Dictionary[StringName, float] = {}
var built_line: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TowerOptionDef:
	var option: TowerOptionDef = TowerOptionDef.new()
	option.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, option.id]
	option.name = reader.read_string(data, "name", own)
	option.description = reader.read_string(data, "description", own)
	option.sign_text = reader.read_string(data, "sign", own)
	option.look = StringName(reader.read_string(data, "look", own))
	var color_text: String = reader.read_string(data, "color", own)
	if not Color.html_is_valid(color_text):
		reader.add_error(own, "couleur invalide « %s »" % color_text)
	option.color = Color.html(color_text) if Color.html_is_valid(color_text) else Color.WHITE
	option.effects = reader.read_optional_float_map(data, "effects", own)
	if option.effects.is_empty():
		reader.add_error(own, "« effects » ne doit pas être vide")
	for effect: StringName in option.effects:
		if not MULTIPLIERS.has(effect) and not DAILY.has(effect):
			reader.add_error(own, "effet inconnu « %s »" % effect)
		elif MULTIPLIERS.has(effect) and option.effects[effect] <= 0.0:
			reader.add_error(own, "le multiplicateur « %s » doit être positif" % effect)
	option.built_line = reader.read_string(data, "built_line", own)
	return option


## Multiplicateur permanent (1 si l'aménagement n'y touche pas).
func factor(effect: StringName) -> float:
	return effects.get(effect, 1.0) if MULTIPLIERS.has(effect) else 1.0


## Gain du soir (0 si l'aménagement n'y touche pas).
func daily(effect: StringName) -> float:
	return effects.get(effect, 0.0) if DAILY.has(effect) else 0.0
