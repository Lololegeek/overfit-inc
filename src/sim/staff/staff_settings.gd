class_name StaffSettings
extends RefCounted
## Réglages de l'équipe (data/staff.json) : taille maximale, candidats,
## indemnités, métiers, traits et noms.

const DEFAULT_PATH: String = "res://data/staff.json"
const ROOT_KEY: String = "staff"

var max_staff: int
var candidates: int
var refresh_days: int
## Indemnité de licenciement, en jours de salaire.
var severance_days: int
var event_chance_per_day: float
var first_names: PackedStringArray
var last_names: PackedStringArray
var roles: Array[StaffRole] = []
var quirks: Array[StaffQuirk] = []
## Événements d'équipe à effets (départ, augmentation, frais, coup de pub).
var team_event_chance_per_day: float = 0.0
var team_events: Array[TeamEvent] = []
## Moral de l'équipe (null : pas de moral, rendement neutre).
var morale: MoraleSettings = null


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> StaffSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> StaffSettings:
	var settings: StaffSettings = StaffSettings.new()
	settings.max_staff = reader.read_int(data, "max_staff", context, 1, 1000)
	settings.candidates = reader.read_int(data, "candidates", context, 1, 20)
	settings.refresh_days = reader.read_int(data, "refresh_days", context, 1, 365)
	settings.severance_days = reader.read_int(data, "severance_days", context, 0, 365)
	settings.event_chance_per_day = reader.read_float(data, "event_chance_per_day", context, 0.0, 1.0)
	settings.first_names = reader.read_string_list(data, "first_names", context)
	settings.last_names = reader.read_string_list(data, "last_names", context)
	for record: Dictionary in reader.read_records(data, "roles", context):
		settings.roles.append(StaffRole.from_dict(record, "%s.roles" % context, reader))
	for record: Dictionary in reader.read_records(data, "quirks", context):
		settings.quirks.append(StaffQuirk.from_dict(record, "%s.quirks" % context, reader))
	if data.has("team_events"):
		settings.team_event_chance_per_day = reader.read_float(data, "team_event_chance_per_day", context, 0.0, 1.0)
		for record: Dictionary in reader.read_records(data, "team_events", context):
			settings.team_events.append(TeamEvent.from_dict(record, "%s.team_events" % context, reader))
	if data.has("morale"):
		var raw: Variant = data["morale"]
		if raw is Dictionary:
			settings.morale = MoraleSettings.from_dict(raw, "%s.morale" % context, reader)
		else:
			reader.add_error(context, "« morale » doit être un objet")
	if settings.roles.is_empty() or settings.quirks.is_empty():
		reader.add_error(context, "il faut au moins un métier et un trait")
	return settings


func find_role(id: StringName) -> StaffRole:
	for role: StaffRole in roles:
		if role.id == id:
			return role
	return null


func find_quirk(id: StringName) -> StaffQuirk:
	for quirk: StaffQuirk in quirks:
		if quirk.id == id:
			return quirk
	return null


## Traits qu'un candidat peut tirer (sans les traits réservés à l'histoire).
func open_quirks() -> Array[StaffQuirk]:
	return quirks.filter(func(quirk: StaffQuirk) -> bool: return not quirk.hidden)
