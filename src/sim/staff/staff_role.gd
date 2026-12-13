class_name StaffRole
extends RefCounted
## Métier qu'on peut embaucher (data/staff.json) : fourchette de salaire,
## palier requis, effets sur l'entreprise et anecdotes du quotidien.

var id: StringName
var name: String
## Salaire journalier tiré entre ces deux bornes, en centimes.
var salary_cents: Vector2i
var min_tier: int
var effects: Dictionary[StringName, float] = {}
var description: String
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> StaffRole:
	var role: StaffRole = StaffRole.new()
	role.id = StringName(reader.read_string(data, "id", context))
	role.name = reader.read_string(data, "name", context)
	var salary: Vector2 = reader.read_range(data, "salary_eur", context, 0.0) * Provider.CENTS_PER_EURO
	role.salary_cents = Vector2i(roundi(salary.x), roundi(salary.y))
	role.min_tier = reader.read_int(data, "min_tier", context, 0, 100)
	role.effects = StaffEffects.read(data, context, reader)
	role.description = reader.read_string(data, "description", context)
	role.lines = reader.read_string_list(data, "lines", context)
	return role
