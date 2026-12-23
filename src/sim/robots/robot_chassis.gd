class_name RobotChassis
extends RefCounted
## Corps de robot que l'on fabrique (data/robots.json) : prix à l'unité, temps
## de fabrication, mémoire de sa puce (elle limite le modèle qu'on y met), allure
## en 3D et métiers qu'il sait faire.

const LOOKS: Array[StringName] = [&"wheels", &"drone", &"legs", &"arm", &"humanoid", &"mecha"]

var id: StringName
var name: String
var description: String
var price_cents: int
var build_days: int
var memory_gb: float
var min_tier: int
var look: StringName
var color: Color
var jobs: Array[StringName] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RobotChassis:
	var chassis: RobotChassis = RobotChassis.new()
	chassis.id = StringName(reader.read_string(data, "id", context))
	var own: String = "%s.%s" % [context, chassis.id]
	chassis.name = reader.read_string(data, "name", own)
	chassis.description = reader.read_string(data, "description", own)
	chassis.price_cents = roundi(reader.read_float(data, "price_eur", own, 1.0) * Provider.CENTS_PER_EURO)
	chassis.build_days = reader.read_int(data, "build_days", own, 1, 60)
	chassis.memory_gb = reader.read_float(data, "memory_gb", own, 0.5, 10000.0)
	chassis.min_tier = reader.read_int(data, "min_tier", own, 0, 20)
	chassis.look = StringName(reader.read_string(data, "look", own))
	if not LOOKS.has(chassis.look):
		reader.add_error(own, "allure inconnue « %s »" % chassis.look)
	var color_text: String = reader.read_string(data, "color", own)
	chassis.color = Color.html(color_text) if Color.html_is_valid(color_text) else Color.WHITE
	for job: String in reader.read_string_list(data, "jobs", own):
		chassis.jobs.append(StringName(job))
	return chassis
