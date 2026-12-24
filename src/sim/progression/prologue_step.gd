class_name PrologueStep
extends RefCounted
## Une étape du prologue (data/prologue.json) : ce qu'il faut faire, où, et
## l'événement de la partie qui la termine.

var id: StringName
var title: String
var text: String
## Touches à l'ordinateur, gestes au téléphone, mains dans le casque.
var hint: String
var touch_hint: String
var hand_hint: String
## Ce qu'il faut montrer : `board`, `computer`, `door`, `bed`, `app:<appli>` ou `none`.
var target: StringName
## Événement qui termine l'étape (voir `PrologueDirector.EVENTS`).
var done: StringName
## Ligne écrite à la craie sur le tableau du garage.
var board: String
## Le temps, en pause depuis le réveil, repart à la fin de cette étape.
var resume_time: bool = false


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> PrologueStep:
	var step: PrologueStep = PrologueStep.new()
	step.id = StringName(reader.read_string(data, "id", context))
	step.title = reader.read_string(data, "title", context)
	step.text = reader.read_string(data, "text", context)
	step.hint = reader.read_string(data, "hint", context)
	step.touch_hint = reader.read_optional_string(data, "touch_hint", context, step.hint)
	step.hand_hint = reader.read_optional_string(data, "hand_hint", context, step.touch_hint)
	step.target = StringName(reader.read_string(data, "target", context))
	step.done = StringName(reader.read_string(data, "done", context))
	step.board = reader.read_string(data, "board", context)
	step.resume_time = reader.read_optional_bool(data, "resume_time", context, false)
	return step


## Appli à mettre en avant sur le PC, ou vide.
func app_target() -> StringName:
	var text_target: String = String(target)
	return StringName(text_target.trim_prefix("app:")) if text_target.begins_with("app:") else &""
