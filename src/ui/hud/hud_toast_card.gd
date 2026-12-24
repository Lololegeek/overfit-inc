class_name HudToastCard
extends PanelContainer
## Une notification du HUD : un médaillon qui dit de quoi il s'agit (bilan,
## objectif, trophée, panne…), un titre court, le message, et une fine barre
## qui se vide pendant que la carte reste affichée.

## Familles de messages : mots à chercher, pictogramme d'appli, caractère de
## repli, couleur. La première qui correspond l'emporte.
const KINDS: Array[Array] = [
	[["bilan du jour"], &"bank", "", Color(0.36, 0.86, 0.62)],
	[["faillite", "rouge"], &"", "!", Color(0.95, 0.38, 0.45)],
	[["panne", "raté", "bad buzz", "crash", "boum"], &"", "!", Color(0.95, 0.38, 0.45)],
	[["objectif"], &"goals", "", Color(0.36, 0.86, 0.62)],
	[["trophée"], &"leaderboard", "", Color(0.98, 0.78, 0.3)],
	[["contrat", "client"], &"client_hub", "", Color(0.45, 0.62, 1.0)],
	[["mail"], &"mail", "", Color(0.3, 0.8, 0.85)],
	[["robot"], &"robofab", "", Color(0.98, 0.7, 0.3)],
	[["agent"], &"agentops", "", Color(0.55, 0.9, 0.55)],
	[["assistant", "abonné"], &"persona", "", Color(0.98, 0.45, 0.68)],
	[["gadget", "breloque", "usine"], &"bidule", "", Color(0.45, 0.62, 1.0)],
	[["sandbox"], &"folies", "", Color(0.98, 0.78, 0.3)],
	[["dormi"], &"", "z", Color(0.6, 0.55, 1.0)],
	[["sauvegard", "partie chargée"], &"saves", "", Color(0.6, 0.62, 0.72)],
]
const DEFAULT_COLOR: Color = Color(0.6, 0.55, 1.0)
const MAX_WIDTH: float = 620.0

var _bar: ColorRect
var color: Color = DEFAULT_COLOR


static func build(text: String) -> HudToastCard:
	var card: HudToastCard = HudToastCard.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var kind: Array = kind_of(text)
	card.color = kind[3]
	var box: StyleBoxFlat = UiKit.glass(14, 0)
	box.border_color = Color(card.color, 0.55)
	box.set_border_width_all(1)
	box.border_width_left = 4
	box.shadow_color = Color(card.color, 0.18)
	box.shadow_size = 14
	card.add_theme_stylebox_override("panel", box)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stack)
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	stack.add_child(margin)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(line)
	line.add_child(OsGlyphBadge.create(kind[1], card.color, 40, true, kind[2]))
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 1)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	var parts: PackedStringArray = split(text)
	var body_width: float = minf(MAX_WIDTH, 40.0 + 8.4 * maxf(parts[0].length(), minf(parts[1].length(), 70.0)))
	if not parts[0].is_empty():
		var title: Label = UiKit.label(parts[0], 15, card.color.lightened(0.35), UiKit.FONT_BOLD)
		texts.add_child(title)
	var body: Label = UiKit.label(parts[1], 16, UiKit.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(body_width, 0)
	body.name = "Text"
	texts.add_child(body)
	card._bar = ColorRect.new()
	card._bar.custom_minimum_size = Vector2(0, 3)
	card._bar.color = Color(card.color, 0.8)
	card._bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(card._bar)
	return card


## Barre de temps restant, de 1 (pleine) à 0.
func set_remaining(ratio: float) -> void:
	if is_instance_valid(_bar):
		_bar.scale.x = clampf(ratio, 0.0, 1.0)


## Titre court et message. « Objectif atteint : X » donne le titre
## « Objectif atteint » et le message « X ». Sans « : » court, pas de titre.
static func split(text: String) -> PackedStringArray:
	var cut: int = text.find(" : ")
	if cut > 0 and cut <= 32:
		return PackedStringArray([text.left(cut), text.substr(cut + 3)])
	return PackedStringArray(["", text])


static func kind_of(text: String) -> Array:
	var lower: String = text.to_lower()
	if lower.begins_with("niveau ") and lower.substr(7, 1).is_valid_int():
		return [[], &"level", "", Color(0.16, 0.84, 0.95)]
	if lower.begins_with("nouvelle appli"):
		for app: OsApp in OsApps.all():
			if text.contains(": %s." % app.title):
				return [[], app.id, "", app.icon_color]
	for kind: Array in KINDS:
		for word: String in kind[0]:
			if lower.contains(word):
				return kind
	if lower.begins_with("+"):
		return [[], &"bank", "", Color(0.36, 0.86, 0.62)]
	return [[], &"", "i", DEFAULT_COLOR]
