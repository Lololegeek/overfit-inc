class_name TeamEvent
extends RefCounted
## Événement d'équipe (data/staff.json, « team_events ») : il touche un
## employé qui a le bon métier ou le bon trait, et coûte, rapporte, fait
## partir ou augmente quelqu'un.

const EFFECTS: Array[StringName] = [&"cash", &"reputation", &"quit", &"raise"]

var id: StringName
var weight: float
## Effectif minimum pour que l'événement arrive.
var min_staff: int
## Métier ou trait requis chez l'employé visé (vide : n'importe qui).
var role_id: StringName
var quirk_id: StringName
var effect: StringName
## Euros pour « cash », points pour « reputation », facteur de salaire pour « raise ».
var value: float
## Effet secondaire facultatif sur la réputation.
var reputation: float
## Effet secondaire facultatif sur le moral de l'équipe.
var morale: float
var lines: PackedStringArray


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> TeamEvent:
	var event: TeamEvent = TeamEvent.new()
	event.id = StringName(reader.read_string(data, "id", context))
	var where: String = "%s.%s" % [context, event.id]
	event.weight = reader.read_optional_float(data, "weight", where, 1.0, 0.0, 100.0)
	event.min_staff = reader.read_int(data, "min_staff", where, 1, 1000) if data.has("min_staff") else 1
	event.role_id = StringName(reader.read_optional_string(data, "role", where))
	event.quirk_id = StringName(reader.read_optional_string(data, "quirk", where))
	event.effect = StringName(reader.read_string(data, "effect", where))
	if not event.effect in EFFECTS:
		reader.add_error(where, "effet inconnu « %s »" % event.effect)
	event.value = reader.read_optional_float(data, "value", where, 0.0, -100000.0, 100000.0)
	event.reputation = reader.read_optional_float(data, "reputation", where, 0.0, -20.0, 20.0)
	event.morale = reader.read_optional_float(data, "morale", where, 0.0, -100.0, 100.0)
	event.lines = reader.read_string_list(data, "lines", where)
	return event


## Vrai si `employee` peut être visé par l'événement.
func fits(employee: Employee) -> bool:
	return (role_id.is_empty() or employee.role_id == role_id) \
			and (quirk_id.is_empty() or employee.quirk_id == quirk_id)
