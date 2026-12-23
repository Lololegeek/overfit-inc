class_name GadgetForm
extends RefCounted
## Forme de gadget IA que l'on peut concevoir (breloque, broche, lunettes…) :
## coût de fabrication, prix juste, attrait et allure en 3D.

const LOOKS: Array[StringName] = [&"charm", &"pin", &"speaker", &"frame", &"plush", &"glasses", &"ring"]

var id: StringName
var name: String
var description: String
var unit_cost_cents: int
var reference_price_cents: int
var appeal: float
var min_tier: int
var look: StringName
var color: Color


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> GadgetForm:
	var form: GadgetForm = GadgetForm.new()
	form.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, form.id]
	form.name = reader.read_string(data, "name", own)
	form.description = reader.read_string(data, "description", own)
	form.unit_cost_cents = roundi(reader.read_float(data, "unit_cost_eur", own, 0.1) * Provider.CENTS_PER_EURO)
	form.reference_price_cents = roundi(reader.read_float(data, "reference_price_eur", own, 1.0) * Provider.CENTS_PER_EURO)
	form.appeal = reader.read_float(data, "appeal", own, 0.1, 5.0)
	form.min_tier = reader.read_int(data, "min_tier", own, 0, 20)
	form.look = StringName(reader.read_string(data, "look", own))
	if not LOOKS.has(form.look):
		reader.add_error(own, "allure inconnue « %s »" % form.look)
	var color_text: String = reader.read_string(data, "color", own)
	form.color = Color.html(color_text) if Color.html_is_valid(color_text) else Color.WHITE
	return form
