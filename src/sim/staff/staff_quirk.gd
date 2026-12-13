class_name StaffQuirk
extends RefCounted
## Petit défaut (ou grand talent) d'un employé : il module son rendement,
## ajoute ses propres effets et ses anecdotes. Un trait caché n'est jamais
## tiré au hasard : il n'arrive que par l'histoire (l'ex-support d'Alibubba).

var id: StringName
var name: String
## Multiplie les effets du métier.
var productivity: float
var effects: Dictionary[StringName, float] = {}
var hidden: bool
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> StaffQuirk:
	var quirk: StaffQuirk = StaffQuirk.new()
	quirk.id = StringName(reader.read_string(data, "id", context))
	quirk.name = reader.read_string(data, "name", context)
	quirk.productivity = reader.read_float(data, "productivity", context, 0.0, 5.0)
	quirk.effects = StaffEffects.read(data, context, reader)
	quirk.hidden = reader.read_optional_bool(data, "hidden", context, false)
	quirk.lines = reader.read_string_list(data, "lines", context)
	return quirk
