class_name ProductEvent
extends RefCounted
## Coup du sort qui touche l'API ou le chatbot (data/products.json, « events »).
## Il ne se déclenche que si le produit visé est en ligne.

const PRODUCT_API: StringName = &"api"
const PRODUCT_CHAT: StringName = &"chat"
## Effets : ajout (valeur × (1 + palier)) ou perte (part de 0 à 1).
const DEVELOPERS: StringName = &"developers"
const LOSE_DEVELOPERS: StringName = &"lose_developers"
const FREE_USERS: StringName = &"free_users"
const PRO_USERS: StringName = &"pro_users"
const LOSE_FREE_USERS: StringName = &"lose_free_users"
const EFFECTS: Dictionary[StringName, StringName] = {
	DEVELOPERS: PRODUCT_API,
	LOSE_DEVELOPERS: PRODUCT_API,
	FREE_USERS: PRODUCT_CHAT,
	PRO_USERS: PRODUCT_CHAT,
	LOSE_FREE_USERS: PRODUCT_CHAT,
}

var id: StringName
var product: StringName
var chance: float
var effect: StringName
var value: float
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ProductEvent:
	var event: ProductEvent = ProductEvent.new()
	event.id = StringName(reader.read_string(data, "id", context))
	event.product = StringName(reader.read_string(data, "product", context))
	event.chance = reader.read_float(data, "chance", context, 0.0, 1.0)
	event.effect = StringName(reader.read_string(data, "effect", context))
	event.value = reader.read_float(data, "value", context, 0.0, 1e6)
	event.lines = reader.read_string_list(data, "lines", context)
	if not EFFECTS.has(event.effect):
		reader.add_error(context, "%s : effet inconnu « %s »" % [event.id, event.effect])
	elif EFFECTS[event.effect] != event.product:
		reader.add_error(context, "%s : l'effet « %s » ne touche pas le produit « %s »" % [event.id, event.effect, event.product])
	if is_loss(event.effect) and event.value > 1.0:
		reader.add_error(context, "%s : une perte est une part entre 0 et 1" % event.id)
	return event


static func is_loss(effect_id: StringName) -> bool:
	return effect_id in [LOSE_DEVELOPERS, LOSE_FREE_USERS]
