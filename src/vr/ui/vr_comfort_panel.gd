class_name VrComfortPanel
extends PanelContainer
## Écran « Confort du casque » du menu pause : de gros boutons, faciles à
## toucher du doigt. Chaque choix s'applique tout de suite.

signal back_pressed

const TURNING: StringName = &"turning"
const SHIELD: StringName = &"shield"
const HANDED: StringName = &"handed"
const HAND_WALK: StringName = &"hand_walk"
const WIDTH: float = 720.0
const BUTTON_HEIGHT: int = 58

var _comfort: VrComfort
var _choices: Dictionary[StringName, Array] = {}


func _init(comfort: VrComfort) -> void:
	_comfort = comfort
	name = "Comfort"
	visible = false
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_stylebox_override("panel", UiKit.glass(20, 26))
	var rows: VBoxContainer = OsStyle.column(12)
	# Plus haut que l'écran du casque : la liste défile, « Retour » reste là.
	var page: VBoxContainer = OsStyle.column(14)
	add_child(page)
	page.add_child(FittedScroll.create(rows, 160.0))
	rows.add_child(UiKit.label("Confort du casque", 30, UiKit.TEXT, UiKit.FONT_BLACK))
	_add_choice(rows, HAND_WALK, "Marcher sans manettes", "Pincez avec la main de la montre et poussez : c'est un joystick. L'autre main tourne ou téléporte.",
			["Joystick invisible", "Téléportation seule"])
	_add_choice(rows, TURNING, "Tourner", "Par crans : le plus doux pour l'estomac.",
			["Crans de 30°", "Crans de 45°", "En continu"])
	_add_choice(rows, SHIELD, "Anti-nausée", "Assombrit les bords de la vue quand on glisse ou qu'on roule.",
			["Aucun", "Léger", "Moyen", "Fort"])
	_add_choice(rows, HANDED, "Main dominante", "Elle vise et elle tourne ; la montre est à l'autre poignet.",
			["Gaucher", "Droitier"])
	var back: Button = UiKit.menu_button("Retour", false, BUTTON_HEIGHT)
	back.name = "Back"
	back.pressed.connect(func() -> void: back_pressed.emit())
	page.add_child(back)
	_comfort.changed.connect(_sync)
	_sync()


## Choisit une option comme le ferait le joueur.
func choose(key: StringName, index: int) -> void:
	match key:
		TURNING:
			_comfort.turning = index as VrComfort.Turning
		SHIELD:
			_comfort.shield = index as VrComfort.Shield
		HANDED:
			_comfort.left_handed = index == 0
		HAND_WALK:
			_comfort.hand_walk = index == 0


func _add_choice(rows: VBoxContainer, key: StringName, title: String, why: String, labels: Array[String]) -> void:
	rows.add_child(OsStyle.section(title))
	rows.add_child(OsStyle.label(why, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	var row: HBoxContainer = OsStyle.row(8)
	row.name = String(key).capitalize()
	rows.add_child(row)
	var buttons: Array[Button] = []
	for index: int in labels.size():
		var button: Button = Button.new()
		button.text = labels[index]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(choose.bind(key, index))
		row.add_child(button)
		buttons.append(button)
	_choices[key] = buttons


func _sync() -> void:
	var chosen: Dictionary[StringName, int] = {
		TURNING: _comfort.turning, SHIELD: _comfort.shield, HANDED: 0 if _comfort.left_handed else 1,
		HAND_WALK: 0 if _comfort.hand_walk else 1,
	}
	for key: StringName in _choices:
		for index: int in _choices[key].size():
			UiKit.style_button(_choices[key][index] as Button, index == chosen[key], BUTTON_HEIGHT)
