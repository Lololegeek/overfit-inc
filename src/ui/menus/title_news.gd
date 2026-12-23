class_name TitleNews
extends RefCounted
## Encart « Nouveau » de l'écran titre : les dernières grosses nouveautés, en
## quelques lignes, pour que le joueur sache où les trouver sur le PC du garage.

const TITLE: String = "Nouveau dans le garage"
const LINES: PackedStringArray = [
	"Persona : vendez votre propre assistant IA au public",
	"Bidule : concevez des gadgets IA et faites-les fabriquer",
	"RoboFab : des robots qui tournent avec vos modèles",
	"AgentOps : des agents IA qui bossent (ou cassent tout)",
	"Des objets à attraper, lancer et renverser en voiture",
]
const WIDTH: float = 300.0


static func create() -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "News"
	card.add_theme_stylebox_override("panel", UiKit.glass(14, 16))
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	card.offset_left = -WIDTH - 24
	card.offset_right = -24
	card.offset_top = 24
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	card.add_child(rows)
	var title: Label = UiKit.label(TITLE, 15, UiKit.GOLD)
	rows.add_child(title)
	for line: String in LINES:
		var item: Label = UiKit.label("•  " + line, 13, UiKit.TEXT_MUTED)
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.custom_minimum_size.x = WIDTH - 32
		rows.add_child(item)
	return card
