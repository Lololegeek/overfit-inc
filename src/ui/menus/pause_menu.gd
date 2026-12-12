class_name PauseMenu
extends CanvasLayer
## Menu pause (Échap) : met l'arbre de scène en pause et libère la souris.
## Donne aussi accès aux paramètres graphiques.

signal resume_requested
signal graphics_changed(settings: GraphicsSettings)

@onready var _card: PanelContainer = $Center/Card
@onready var _resume_button: Button = %ResumeButton
@onready var _quit_button: Button = %QuitButton

var _graphics_button: Button
var _graphics_panel: GraphicsSettingsPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_add_graphics_entry()
	_resume_button.pressed.connect(func() -> void: resume_requested.emit())
	_quit_button.pressed.connect(func() -> void: get_tree().quit())
	# Le navigateur ne laisse pas un jeu web se fermer lui-même.
	_quit_button.visible = not OS.has_feature("web")


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(InputActions.PAUSE_MENU):
		get_viewport().set_input_as_handled()
		resume_requested.emit()


func set_graphics(settings: GraphicsSettings) -> void:
	_graphics_panel.show_settings(settings)


func graphics_panel() -> GraphicsSettingsPanel:
	return _graphics_panel


func show_graphics() -> void:
	_card.visible = false
	_graphics_panel.visible = true


func show_main() -> void:
	_graphics_panel.visible = false
	_card.visible = true


func is_open() -> bool:
	return visible


func open() -> void:
	show_main()
	visible = true
	get_tree().paused = true
	_resume_button.grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false


## Bouton « Graphismes » au style des autres boutons secondaires, et écran des
## réglages à la place de la carte du menu.
func _add_graphics_entry() -> void:
	_graphics_button = _quit_button.duplicate() as Button
	_graphics_button.name = "GraphicsButton"
	_graphics_button.text = "Graphismes"
	_graphics_button.unique_name_in_owner = false
	_quit_button.add_sibling(_graphics_button)
	_quit_button.get_parent().move_child(_graphics_button, _quit_button.get_index())
	_graphics_button.pressed.connect(show_graphics)
	_graphics_panel = GraphicsSettingsPanel.new()
	_graphics_panel.settings_changed.connect(func(settings: GraphicsSettings) -> void: graphics_changed.emit(settings))
	_graphics_panel.back_pressed.connect(show_main)
	_card.get_parent().add_child(_graphics_panel)
