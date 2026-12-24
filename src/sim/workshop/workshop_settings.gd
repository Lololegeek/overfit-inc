class_name WorkshopSettings
extends RefCounted
## Atelier de montage : le rayon des composants, les plans et les réglages
## (data/components.json et data/blueprints.json).

const COMPONENTS_PATH: String = "res://data/components.json"
const BLUEPRINTS_PATH: String = "res://data/blueprints.json"
const DEFAULT_GPU: String = "default"

var components: Array[ComponentDef] = []
var blueprints: Array[BlueprintDef] = []
var max_orders: int
## Montage par le stagiaire : supplément, et risque de panne en plus.
var delegate_fee_cents: int
var delegate_fail: float
## Part du prix rendue quand on annule un montage.
var cancel_ratio: float
var paste_low: float
var paste_high: float
var paste_fail_low: float
var paste_fail_high: float
var base_watts: float
## Marge demandée à l'alimentation au-dessus de la consommation.
var psu_margin: float
var _gpu_models: Dictionary[String, String] = {}
var _lines: Dictionary[StringName, PackedStringArray] = {}
var _by_id: Dictionary[StringName, ComponentDef] = {}


static func load_file(reader: DataReader) -> WorkshopSettings:
	var settings: WorkshopSettings = from_dict(DataReader.settings_root(COMPONENTS_PATH, "workshop", reader), COMPONENTS_PATH, reader)
	settings._read_blueprints(DataReader.settings_root(BLUEPRINTS_PATH, "blueprints", reader), BLUEPRINTS_PATH, reader)
	return settings


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> WorkshopSettings:
	var settings: WorkshopSettings = WorkshopSettings.new()
	settings.max_orders = reader.read_int(data, "max_orders", context, 1, 20)
	settings.delegate_fee_cents = roundi(reader.read_float(data, "delegate_fee_eur", context, 0.0) * EconomySettings.CENTS_PER_EURO)
	settings.delegate_fail = reader.read_float(data, "delegate_fail", context, 0.5, 5.0)
	settings.cancel_ratio = reader.read_float(data, "cancel_ratio", context, 0.0, 1.0)
	var ideal: PackedFloat64Array = PackedFloat64Array(data.get("paste_ideal", [0.3, 0.7]) as Array)
	settings.paste_low = ideal[0]
	settings.paste_high = ideal[1]
	settings.paste_fail_low = reader.read_float(data, "paste_fail_low", context, 1.0, 5.0)
	settings.paste_fail_high = reader.read_float(data, "paste_fail_high", context, 1.0, 5.0)
	settings.base_watts = reader.read_float(data, "base_watts", context, 0.0)
	settings.psu_margin = reader.read_float(data, "psu_margin", context, 1.0, 3.0)
	var models: Dictionary = data.get("gpu_models", {}) as Dictionary
	for key: String in models:
		settings._gpu_models[key] = str(models[key])
	for key: String in ["dead", "success", "robot_success", "paste_high", "paste_low", "delegate", "finish", "robot_finish"]:
		settings._lines[StringName(key)] = reader.read_string_list(data, "%s_lines" % key, context)
	for record: Dictionary in reader.read_records(data, "components", context):
		var part: ComponentDef = ComponentDef.from_dict(record, "%s.components" % context, reader)
		if settings._by_id.has(part.id):
			reader.add_error(context, "composant en double « %s »" % part.id)
		settings._by_id[part.id] = part
		settings.components.append(part)
	return settings


func _read_blueprints(data: Dictionary, context: String, reader: DataReader) -> void:
	for record: Dictionary in reader.read_records(data, "list", context):
		var plan: BlueprintDef = BlueprintDef.from_dict(record, context, reader)
		blueprints.append(plan)
		for kind: StringName in kinds_of(plan):
			if parts_for(plan.form, kind).is_empty():
				reader.add_error(context, "aucun composant « %s » pour « %s »" % [kind, plan.id])


func find(id: StringName) -> ComponentDef:
	return _by_id.get(id)


func blueprint(id: StringName) -> BlueprintDef:
	for plan: BlueprintDef in blueprints:
		if plan.id == id:
			return plan
	return null


func blueprint_for_look(look: StringName) -> BlueprintDef:
	for plan: BlueprintDef in blueprints:
		if not plan.look.is_empty() and plan.look == look:
			return plan
	return null


## Familles à choisir pour un plan, dans l'ordre du montage, visserie en dernier.
func kinds_of(plan: BlueprintDef) -> Array[StringName]:
	var kinds: Array[StringName] = []
	if not plan.base_kind.is_empty():
		kinds.append(plan.base_kind)
	for mount: MountDef in plan.mounts():
		if not mount.kind.is_empty() and not kinds.has(mount.kind):
			kinds.append(mount.kind)
	kinds.append(&"fasteners")
	return kinds


func parts_for(form: StringName, kind: StringName) -> Array[ComponentDef]:
	var result: Array[ComponentDef] = []
	for part: ComponentDef in components:
		if part.kind == kind and part.fits_form(form):
			result.append(part)
	return result


func gpu_model(gpu: GpuSpec) -> String:
	if gpu.segment == GpuSpec.Segment.DATACENTER:
		return _gpu_models.get("datacenter", "")
	return _gpu_models.get(gpu.vendor, _gpu_models.get(DEFAULT_GPU, ""))


func line(key: StringName, rng: RngService) -> String:
	return Provider.pick_line(_lines.get(key, PackedStringArray()), rng)
