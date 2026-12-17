class_name FeedSettings
extends RefCounted
## Réglages et textes du réseau social Pioupiou (data/pioupiou.json) :
## comptes, posts de remplissage et réactions à ce qui arrive au joueur.

const DEFAULT_PATH: String = "res://data/pioupiou.json"
const ROOT_KEY: String = "pioupiou"
const TRIGGERS: Array[StringName] = [&"outage", &"sla_fail", &"sla_good", &"tier", &"goal", &"megaproject", &"launch"]

var posts_per_day_min: int = 2
var posts_per_day_max: int = 4
var max_kept: int = 40
var accounts: Array[FeedAccount] = []
var filler: Array[FeedLine] = []
var reactions: Dictionary[StringName, Array] = {}


static func load_file(reader: DataReader, path: String = DEFAULT_PATH) -> FeedSettings:
	return from_dict(DataReader.settings_root(path, ROOT_KEY, reader), path, reader)


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FeedSettings:
	var settings: FeedSettings = FeedSettings.new()
	settings.posts_per_day_min = reader.read_int(data, "posts_per_day_min", context, 0, 20)
	settings.posts_per_day_max = reader.read_int(data, "posts_per_day_max", context, settings.posts_per_day_min, 20)
	settings.max_kept = reader.read_int(data, "max_kept", context, 1, 500)
	for record: Dictionary in reader.read_records(data, "accounts", context):
		settings.accounts.append(FeedAccount.from_dict(record, "%s.accounts" % context, reader))
	for record: Dictionary in reader.read_records(data, "filler", context):
		settings.filler.append(settings._checked(FeedLine.from_dict(record, "%s.filler" % context, reader), context, reader))
	var raw: Variant = data.get("reactions", {})
	if not raw is Dictionary:
		reader.add_error(context, "« reactions » doit être un objet")
		raw = {}
	for trigger: StringName in TRIGGERS:
		var lines: Array[FeedLine] = []
		for record: Dictionary in reader.read_records(raw, String(trigger), "%s.reactions" % context):
			lines.append(settings._checked(FeedLine.from_dict(record, "%s.reactions.%s" % [context, trigger], reader), context, reader))
		settings.reactions[trigger] = lines
	return settings


func find_account(id: StringName) -> FeedAccount:
	for account: FeedAccount in accounts:
		if account.id == id:
			return account
	return null


func reaction_lines(trigger: StringName) -> Array[FeedLine]:
	var lines: Array[FeedLine] = []
	for line: FeedLine in reactions.get(trigger, []):
		lines.append(line)
	return lines


func _checked(line: FeedLine, context: String, reader: DataReader) -> FeedLine:
	if find_account(line.account_id) == null:
		reader.add_error(context, "compte inconnu « %s »" % line.account_id)
	return line
