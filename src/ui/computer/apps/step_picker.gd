class_name StepPicker
extends RefCounted
## Réglage « − valeur + » pour choisir dans une grille de valeurs (prix,
## quotas). Gros boutons, utilisable au doigt sur téléphone.


## `on_step` reçoit -1 ou +1. Les boutons s'appellent `<name>_Down` et `<name>_Up`.
static func build(id: String, caption: String, value_text: String, on_step: Callable) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row(8)
	line.name = id
	var title: Label = OsStyle.label(caption, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED)
	title.custom_minimum_size = Vector2(230, 0)
	line.add_child(title)
	line.add_child(_arrow("%s_Down" % id, "−", on_step, -1))
	var value: Label = OsStyle.label(value_text, OsStyle.SIZE_BODY)
	value.name = "%s_Value" % id
	value.custom_minimum_size = Vector2(120, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(value)
	line.add_child(_arrow("%s_Up" % id, "+", on_step, 1))
	return line


static func _arrow(node_name: String, glyph: String, on_step: Callable, direction: int) -> Button:
	var button: Button = OsStyle.button(glyph)
	button.name = node_name
	button.custom_minimum_size = Vector2(36, 30)
	button.pressed.connect(func() -> void: on_step.call(direction))
	return button
