class_name ReactionDef
extends RefCounted
## Une réaction à ce que le joueur fait à quelqu'un (data/reactions.json) : ce
## qu'il dit, ce qu'il joue, le geste qu'il rend, un son, et parfois une cascade.

## `fall` : il s'effondre puis se relève ; `flee` : il s'enfuit (les passants) ;
## `spin` et `hop` : pour les robots.
const STUNTS: Array[StringName] = [&"none", &"fall", &"flee", &"spin", &"hop"]

var lines: PackedStringArray = []
var animation: StringName = &"Idle_Talking"
## Geste rendu du bras gauche (PersonGesture), ou vide.
var gesture: StringName = &""
var stunt: StringName = &"none"
var sound: StringName = &""
var seconds: float = 3.2


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> ReactionDef:
	var reaction: ReactionDef = ReactionDef.new()
	reaction.lines = reader.read_string_list(data, "lines", context)
	if reaction.lines.is_empty():
		reader.add_error(context, "il faut au moins une réplique")
	reaction.animation = StringName(reader.read_optional_string(data, "anim", context, "Idle_Talking"))
	if not PersonLook.ANIMATIONS.has(reaction.animation):
		reader.add_error(context, "animation inconnue « %s »" % reaction.animation)
	reaction.gesture = StringName(reader.read_optional_string(data, "gesture", context))
	if reaction.gesture != &"" and not PersonGesture.POSES.has(reaction.gesture):
		reader.add_error(context, "geste inconnu « %s »" % reaction.gesture)
	reaction.stunt = StringName(reader.read_optional_string(data, "stunt", context, "none"))
	if not STUNTS.has(reaction.stunt):
		reader.add_error(context, "cascade inconnue « %s »" % reaction.stunt)
	reaction.sound = StringName(reader.read_optional_string(data, "sound", context))
	if reaction.sound != &"" and not SoundLibrary.exists(reaction.sound):
		reader.add_error(context, "son inconnu « %s »" % reaction.sound)
	reaction.seconds = reader.read_optional_float(data, "seconds", context, 3.2, 0.5, 12.0)
	return reaction


func pick_line() -> String:
	return lines[randi() % lines.size()]
