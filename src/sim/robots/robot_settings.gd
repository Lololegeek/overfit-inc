class_name RobotSettings
extends RefCounted
## Catalogue des robots (data/robots.json) : corps, métiers, noms et limites.

const DEFAULT_PATH: String = "res://data/robots.json"
const ROOT_KEY: String = "robots"

var max_lines: int = 6
var max_units_per_line: int = 60
## Part de la recette du jour qui part en électricité et en réparations.
var upkeep_share: float = 0.12
var names: PackedStringArray
## Ce que disent les robots qu'on croise dans la rue.
var chatter: PackedStringArray
var chassis: Array[RobotChassis] = []
var jobs: Array[RobotJob] = []
var fleet: FleetSettings = FleetSettings.new()
## Grades d'une gamme, du débutant au sommet.
var ranks: Array[RobotRank] = []
## Agences ouvertes au plus, et villes où l'on peut s'installer.
var max_agencies: int = 3
var agencies: Array[AgencyDef] = []


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> RobotSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RobotSettings:
	var settings: RobotSettings = RobotSettings.new()
	settings.max_lines = reader.read_int(data, "max_lines", context, 1, 50)
	settings.max_units_per_line = reader.read_int(data, "max_units_per_line", context, 1, 10000)
	settings.upkeep_share = reader.read_float(data, "upkeep_share", context, 0.0, 1.0)
	for record: Dictionary in reader.read_records(data, "ranks", context):
		settings.ranks.append(RobotRank.from_dict(record, "%s.ranks" % context, reader))
	if settings.ranks.is_empty() or settings.ranks[0].days != 0:
		reader.add_error(context, "le premier grade doit commencer à 0 jour")
	settings.max_agencies = reader.read_int(data, "max_agencies", context, 0, 20)
	for record: Dictionary in reader.read_records(data, "agencies", context):
		settings.agencies.append(AgencyDef.from_dict(record, "%s.agencies" % context, reader))
	settings.names = reader.read_string_list(data, "names", context)
	settings.chatter = reader.read_string_list(data, "chatter", context)
	for record: Dictionary in reader.read_records(data, "jobs", context):
		settings.jobs.append(RobotJob.from_dict(record, "%s.jobs" % context, reader))
	for record: Dictionary in reader.read_records(data, "chassis", context):
		var body: RobotChassis = RobotChassis.from_dict(record, "%s.chassis" % context, reader)
		for job_id: StringName in body.jobs:
			if settings.find_job(job_id) == null:
				reader.add_error(context, "le robot « %s » fait un métier inconnu « %s »" % [body.id, job_id])
		settings.chassis.append(body)
	if data.has("fleet") and data["fleet"] is Dictionary:
		settings.fleet = FleetSettings.from_dict(data["fleet"], "%s.fleet" % context, reader)
	return settings


func find_chassis(id: StringName) -> RobotChassis:
	for body: RobotChassis in chassis:
		if body.id == id:
			return body
	return null


func find_agency(id: StringName) -> AgencyDef:
	for agency: AgencyDef in agencies:
		if agency.id == id:
			return agency
	return null


func find_job(id: StringName) -> RobotJob:
	for job: RobotJob in jobs:
		if job.id == id:
			return job
	return null
