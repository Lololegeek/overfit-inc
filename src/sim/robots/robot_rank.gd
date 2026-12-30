class_name RobotRank
extends RefCounted
## Grade d'une gamme de robots (data/robots.json, « ranks ») : après assez de
## jours de travail, elle est mieux payée et fait moins de bêtises.

var name: String
## Jours de travail pour l'atteindre.
var days: int
## Multiplicateurs de la paie et des bêtises.
var pay: float
var incidents: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> RobotRank:
	var rank: RobotRank = RobotRank.new()
	rank.name = reader.read_string(data, "name", context)
	rank.days = reader.read_int(data, "days", context, 0, 10000)
	rank.pay = reader.read_float(data, "pay", context, 0.1, 10.0)
	rank.incidents = reader.read_float(data, "incidents", context, 0.0, 10.0)
	return rank
