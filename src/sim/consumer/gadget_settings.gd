class_name GadgetSettings
extends RefCounted
## Réglages des gadgets IA vendus au public (data/consumer.json, « gadgets »).

var min_tier: int = 1
var max_designs: int = 6
var design_cents: int = 0
var lead_days: int = 5
var batch_steps: Array[int] = []
var price_elasticity: float = 1.6
## Ventes par jour d'un gadget de référence, au palier 0.
var base_demand: float = 6.0
var tier_growth: float = 1.8
## Part des acheteurs qui s'abonnent à l'assistant du gadget.
var activation: float = 0.6
var defect_chance: float = 0.04
var factory: String = "l'usine"
## Noms proposés au hasard pour un nouveau gadget.
var names: PackedStringArray
var forms: Array[GadgetForm] = []
var options: Array[GadgetOption] = []
var defects: Array[ConsumerIncident] = []
var stories: PackedStringArray
var retail: RetailSettings = RetailSettings.new()


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> GadgetSettings:
	var settings: GadgetSettings = GadgetSettings.new()
	settings.min_tier = reader.read_int(data, "min_tier", context, 0, 20)
	settings.max_designs = reader.read_int(data, "max_designs", context, 1, 50)
	settings.design_cents = roundi(reader.read_float(data, "design_eur", context, 0.0) * Provider.CENTS_PER_EURO)
	settings.lead_days = reader.read_int(data, "lead_days", context, 0, 60)
	for batch: float in reader.read_number_list(data, "batch_steps", context, 1.0):
		settings.batch_steps.append(roundi(batch))
	settings.price_elasticity = reader.read_float(data, "price_elasticity", context, 0.0)
	settings.base_demand = reader.read_float(data, "base_demand", context, 0.0)
	settings.tier_growth = reader.read_float(data, "tier_growth", context, 0.0)
	settings.activation = reader.read_float(data, "activation", context, 0.0, 1.0)
	settings.defect_chance = reader.read_float(data, "defect_chance", context, 0.0, 1.0)
	settings.factory = reader.read_string(data, "factory", context)
	settings.names = reader.read_string_list(data, "names", context)
	for record: Dictionary in reader.read_records(data, "forms", context):
		settings.forms.append(GadgetForm.from_dict(record, context + ".forms", reader))
	for record: Dictionary in reader.read_records(data, "options", context):
		settings.options.append(GadgetOption.from_dict(record, context + ".options", reader))
	for record: Dictionary in reader.read_records(data, "defects", context):
		settings.defects.append(ConsumerIncident.from_dict(record, context + ".defects", reader))
	settings.stories = reader.read_string_list(data, "stories", context)
	if data.has("retail") and data["retail"] is Dictionary:
		settings.retail = RetailSettings.from_dict(data["retail"], context + ".retail", reader)
	return settings


func find_form(id: StringName) -> GadgetForm:
	for form: GadgetForm in forms:
		if form.id == id:
			return form
	return null


func find_option(id: StringName) -> GadgetOption:
	for option: GadgetOption in options:
		if option.id == id:
			return option
	return null


## Remise de volume sur une commande : plus on en fabrique, moins chaque pièce coûte.
static func volume_factor(units: int) -> float:
	if units >= 20000:
		return 0.65
	if units >= 5000:
		return 0.75
	if units >= 1000:
		return 0.85
	return 1.0
