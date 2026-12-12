class_name PauseMenu
extends CanvasLayer
## Menu pause (Échap) : met l'arbre de scène en pause et libère la souris.

signal resume_requested

@onready var _resume_button: Button = %ResumeButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	_quit_button.pressed.connect(func() -> void: get_tree().quit())
	# Le navigateur ne laisse pas un jeu web se fermer lui-même.
	_quit_button.visible = not OS.has_feature("web")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(InputActions.PAUSE_MENU):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	get_tree().paused = true
	_resume_button.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
