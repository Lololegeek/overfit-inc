class_name PauseMenu
extends CanvasLayer
## Menu pause (Échap) : met l'arbre de scène en pause et libère la souris.
## Donne aussi accès aux paramètres graphiques.

signal resume_requested
signal graphics_changed(settings: GraphicsSettings)
signal skip_prologue_requested

@onready var _card: PanelContainer = $Center/Card
@onready var _resume_button: Button = %ResumeButton
@onready var _quit_button: Button = %QuitButton

var _graphics_button: Button
var _skip_prologue_button: Button
var _graphics_panel: GraphicsSettingsPanel
## Réglages du casque, seulement en VR.
var _comfort_button: Button
var _comfort_panel: VrComfortPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_add_graphics_entry()
	_add_comfort_entry()
	_add_skip_prologue_entry()
	_apply_style()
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


func comfort_panel() -> VrComfortPanel:
	return _comfort_panel


func show_comfort() -> void:
	_card.visible = false
	_comfort_panel.visible = true


func show_main() -> void:
	_graphics_panel.visible = false
	if _comfort_panel != null:
		_comfort_panel.visible = false
	_card.visible = true


## Le bouton « Passer le prologue » n'apparaît que pendant le prologue.
func set_prologue_skippable(value: bool) -> void:
	_skip_prologue_button.visible = value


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


## Habillage aux couleurs du jeu : verre fumé, titre en Inter Display Black.
func _apply_style() -> void:
	($Dim as ColorRect).color = Color(0.04, 0.025, 0.1, 0.78)
	_card.add_theme_stylebox_override("panel", UiKit.glass(20, 26))
	_card.custom_minimum_size = Vector2(440, 0)
	var title: Label = $Center/Card/Rows/Title as Label
	# Le logo au-dessus du titre, comme sur l'écran titre.
	var emblem: TextureRect = TextureRect.new()
	emblem.name = "Emblem"
	emblem.texture = UiKit.LOGO_EMBLEM
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(0, 72)
	title.add_sibling(emblem)
	title.get_parent().move_child(emblem, title.get_index())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	($Center/Card/Rows/Subtitle as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	($Center/Card/Rows/Subtitle as Label).add_theme_font_size_override("font_size", 17)
	title.add_theme_font_override("font", UiKit.FONT_BLACK)
	title.add_theme_font_size_override("font_size", 34)
	($Center/Card/Rows/Subtitle as Label).add_theme_color_override("font_color", UiKit.TEXT_MUTED)
	for button: Button in [_resume_button, _comfort_button, _graphics_button, _skip_prologue_button, _quit_button]:
		if button == null:
			continue
		UiKit.style_button(button, button == _resume_button, 54)
		# Le menu pause se pilote aussi au clavier et à la manette.
		button.focus_mode = Control.FOCUS_ALL
	_quit_button.add_theme_color_override("font_color", UiKit.TEXT_MUTED)


## Bouton « Graphismes » au style des autres boutons secondaires, et écran des
## réglages à la place de la carte du menu.
func _add_graphics_entry() -> void:
	_graphics_button = _quit_button.duplicate() as Button
	_graphics_button.name = "GraphicsButton"
	_graphics_button.text = "Graphismes et son"
	_graphics_button.unique_name_in_owner = false
	_quit_button.add_sibling(_graphics_button)
	_quit_button.get_parent().move_child(_graphics_button, _quit_button.get_index())
	_graphics_button.pressed.connect(show_graphics)
	_graphics_panel = GraphicsSettingsPanel.new()
	_graphics_panel.settings_changed.connect(func(settings: GraphicsSettings) -> void: graphics_changed.emit(settings))
	_graphics_panel.back_pressed.connect(show_main)
	_card.get_parent().add_child(_graphics_panel)


func _add_comfort_entry() -> void:
	if not VrMode.active:
		return
	_comfort_button = _quit_button.duplicate() as Button
	_comfort_button.name = "ComfortButton"
	_comfort_button.text = "Confort du casque"
	_comfort_button.unique_name_in_owner = false
	_graphics_button.add_sibling(_comfort_button)
	_graphics_button.get_parent().move_child(_comfort_button, _graphics_button.get_index())
	_comfort_button.pressed.connect(show_comfort)
	_comfort_panel = VrComfortPanel.new(VrMode.comfort)
	_comfort_panel.back_pressed.connect(show_main)
	_card.get_parent().add_child(_comfort_panel)


func _add_skip_prologue_entry() -> void:
	_skip_prologue_button = _quit_button.duplicate() as Button
	_skip_prologue_button.name = "SkipPrologueButton"
	_skip_prologue_button.text = "Passer le prologue"
	_skip_prologue_button.unique_name_in_owner = false
	_skip_prologue_button.visible = false
	_quit_button.add_sibling(_skip_prologue_button)
	_quit_button.get_parent().move_child(_skip_prologue_button, _quit_button.get_index())
	_skip_prologue_button.pressed.connect(func() -> void: skip_prologue_requested.emit())
