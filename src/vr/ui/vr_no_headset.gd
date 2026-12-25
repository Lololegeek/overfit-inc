class_name VrNoHeadset
extends CanvasLayer
## Sur ordinateur, quand on demande la VR et qu'aucun casque ne répond : quoi
## vérifier, puis réessayer ou jouer sur l'écran.

const STEPS: PackedStringArray = [
	"Allumez le casque et reliez-le au PC : câble ou Air Link pour un Quest, Steam Link marche aussi.",
	"Lancez SteamVR ou Meta Quest Link avant le jeu.",
	"Dans ses réglages, choisissez ce logiciel comme « OpenXR actif » (runtime par défaut).",
]
const WIDTH: float = 720.0


func _init() -> void:
	name = "NoHeadset"
	layer = 30
	add_child(TitleBackdrop.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.glass(20, 28))
	center.add_child(card)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 16)
	card.add_child(rows)
	rows.add_child(UiKit.label("Aucun casque en vue", 32, UiKit.TEXT, UiKit.FONT_BLACK))
	rows.add_child(_text("Le jeu a regardé partout, même sous le lit de camp.", UiKit.TEXT_MUTED))
	for k: int in STEPS.size():
		rows.add_child(_text("%d.  %s" % [k + 1, STEPS[k]], UiKit.TEXT))
	_button(rows, "Réessayer", true, "RetryButton", func() -> void: VrLaunch.restart(get_tree(), true))
	_button(rows, "Jouer sur l'écran", false, "ScreenButton", func() -> void: VrLaunch.restart(get_tree(), false))
	_button(rows, "Quitter", false, "QuitButton", func() -> void: get_tree().quit())


func _text(text: String, color: Color) -> Label:
	var label: Label = UiKit.label(text, 19, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH, 0)
	return label


func _button(rows: VBoxContainer, text: String, primary: bool, node_name: String, action: Callable) -> void:
	var button: Button = UiKit.menu_button(text, primary)
	button.name = node_name
	button.pressed.connect(action)
	rows.add_child(button)
