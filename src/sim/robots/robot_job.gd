class_name RobotJob
extends RefCounted
## Métier qu'un robot peut faire (data/robots.json) : ce qu'il rapporte par jour
## et par robot, la qualité de cerveau qu'il demande, la taille du marché et
## les bêtises possibles.

var id: StringName
var name: String
var pay_cents: int
## Qualité de modèle attendue (score moyen aux benchs, comme les produits).
var min_quality: float
## Robots que le marché absorbe : au-delà, les suivants n'ont plus de clients.
var market: int
var lines: PackedStringArray
var incidents: Array[RobotIncident] = []


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RobotJob:
	var job: RobotJob = RobotJob.new()
	job.id = StringName(reader.read_string(data, "id", context))
	var job_context: String = "%s.%s" % [context, job.id]
	job.name = reader.read_string(data, "name", job_context)
	job.pay_cents = roundi(reader.read_float(data, "pay_eur", job_context, 0.0) * Provider.CENTS_PER_EURO)
	job.min_quality = reader.read_float(data, "min_quality", job_context, 0.0, 100.0)
	job.market = reader.read_int(data, "market", job_context, 1, 10000)
	job.lines = reader.read_string_list(data, "lines", job_context)
	for record: Dictionary in reader.read_records(data, "incidents", job_context):
		job.incidents.append(RobotIncident.from_dict(record, "%s.incidents" % job_context, reader))
	return job


## Part du travail réussie selon la qualité du cerveau (de 0,05 à 0,97).
func success(quality: float) -> float:
	return clampf(0.6 + (quality - min_quality) / 40.0, 0.05, 0.97)
