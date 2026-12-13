class_name PitchStyle
extends RefCounted
## Une façon de pitcher : plus sûre, plus chère ou plus spectaculaire.

var id: StringName
var name: String
var description: String
var chance_bonus: float
var valuation_multiplier: float
var hype_on_success: float
var hype_on_failure: float


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PitchStyle:
	var style: PitchStyle = PitchStyle.new()
	style.id = StringName(reader.read_string(data, "id", context))
	style.name = reader.read_string(data, "name", context)
	style.description = reader.read_string(data, "description", context)
	style.chance_bonus = reader.read_float(data, "chance_bonus", context, -1.0, 1.0)
	style.valuation_multiplier = reader.read_float(data, "valuation_multiplier", context, 0.1, 10.0)
	style.hype_on_success = reader.read_float(data, "hype_on_success", context, -100.0, 100.0)
	style.hype_on_failure = reader.read_float(data, "hype_on_failure", context, -100.0, 100.0)
	return style
