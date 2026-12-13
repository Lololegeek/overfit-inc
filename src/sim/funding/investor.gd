class_name Investor
extends RefCounted
## Un investisseur (parodique) et les levées où on peut le pitcher.

var id: StringName
var name: String
var rounds: Array[StringName] = []
var valuation_multiplier: float
var chance_bonus: float
var description: String
var success_lines: PackedStringArray
var failure_lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> Investor:
	var investor: Investor = Investor.new()
	investor.id = StringName(reader.read_string(data, "id", context))
	investor.name = reader.read_string(data, "name", context)
	for round_id: String in reader.read_string_list(data, "rounds", context):
		investor.rounds.append(StringName(round_id))
	investor.valuation_multiplier = reader.read_float(data, "valuation_multiplier", context, 0.1, 10.0)
	investor.chance_bonus = reader.read_float(data, "chance_bonus", context, -1.0, 1.0)
	investor.description = reader.read_string(data, "description", context)
	investor.success_lines = reader.read_string_list(data, "success_lines", context)
	investor.failure_lines = reader.read_string_list(data, "failure_lines", context)
	return investor
