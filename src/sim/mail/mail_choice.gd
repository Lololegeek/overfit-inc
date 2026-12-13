class_name MailChoice
extends RefCounted
## Une réponse qu'on peut donner à un mail (un bouton sous le mail).

var id: StringName
var label: String


func _init(choice_id: StringName, text: String) -> void:
	id = choice_id
	label = text
