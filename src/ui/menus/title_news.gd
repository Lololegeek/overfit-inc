class_name TitleNews
extends RefCounted
## Encart « Nouveau » de l'écran titre : les dernières grosses nouveautés, en
## quelques lignes, pour que le joueur sache où les trouver sur le PC du garage.

const TITLE: String = "Nouveau dans le garage"
## Paires « appli dont l'icône s'affiche, ligne ». Une appli vide : pas d'icône.
const LINES: Array[Array] = [
	[&"persona", "Persona : vendez votre propre assistant IA au public"],
	[&"robofab", "RoboFab : des robots, et de grandes boîtes qui les louent par dizaines"],
	[&"bidule", "Bidule : des gadgets IA, et des enseignes qui en prennent des lots"],
	[&"agentops", "AgentOps : des agents IA qui bossent (ou cassent tout)"],
	[&"mail", "Saga : saisons 9 et 10, le pigeon consultant puis le film"],
	[&"", "Début de partie plus clair : les applis arrivent au fil des objectifs, et le jeu a du son"],
	[&"", "Garage : vitrine des robots, écran de bord en direct, objets à lancer"],
]
const WIDTH: float = 400.0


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
	rows.add_theme_constant_override("separation", 10)
	var title: Label = UiKit.label(TITLE, 19, UiKit.GOLD, UiKit.FONT_BLACK)
	rows.add_child(title)
	for entry: Array in LINES:
		var line: HBoxContainer = HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var app: OsApp = OsApps.find(entry[0] as StringName) if entry[0] != &"" else null
		if app != null:
			line.add_child(OsIcon.create(app, 34))
		else:
			var dot: OsGlyphBadge = OsGlyphBadge.create(&"", UiKit.GOLD, 34, true, "!")
			line.add_child(dot)
		var item: Label = UiKit.label(str(entry[1]), 15, UiKit.TEXT)
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size.x = WIDTH - 90
		line.add_child(item)
		rows.add_child(line)
	return card
