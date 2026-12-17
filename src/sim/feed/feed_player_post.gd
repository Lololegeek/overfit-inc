class_name FeedPlayerPost
extends RefCounted
## Post que le joueur peut publier sur Pioupiou, une fois par jour : de la
## hype ou de la réputation, avec un risque de bad buzz (une réponse d'un autre
## compte qui coûte de la hype ou de la réputation).

var id: StringName
var label: String
var text: String
var hype: float
var reputation: float
var backfire_chance: float
var backfire: FeedLine
var backfire_hype: float
var backfire_reputation: float
## Seulement le lendemain d'une panne (les excuses publiques).
var after_outage: bool


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> FeedPlayerPost:
	var post: FeedPlayerPost = FeedPlayerPost.new()
	post.id = StringName(reader.read_string(data, "id", context))
	post.label = reader.read_string(data, "label", context)
	post.text = reader.read_string(data, "text", context)
	post.hype = reader.read_float(data, "hype", context, -20.0, 20.0)
	post.reputation = reader.read_float(data, "reputation", context, -10.0, 10.0)
	post.backfire_chance = reader.read_float(data, "backfire_chance", context, 0.0, 1.0)
	var raw: Variant = data.get("backfire", {})
	post.backfire = FeedLine.from_dict(raw if raw is Dictionary else {}, "%s.backfire" % context, reader)
	post.backfire_hype = reader.read_float(data, "backfire_hype", context, -20.0, 20.0)
	post.backfire_reputation = reader.read_float(data, "backfire_reputation", context, -10.0, 10.0)
	post.after_outage = reader.read_optional_bool(data, "after_outage", context, false)
	return post
