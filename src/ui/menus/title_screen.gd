class_name TitleScreen
extends CanvasLayer
## Écran titre : continuer la dernière partie, en commencer une, lancer le mode
## Sandbox, charger un emplacement ou quitter. Fond animé et logo du jeu.

signal new_game_requested
signal sandbox_requested
signal load_requested(slot: int)

const TAGLINES: PackedStringArray = [
	"Du garage au numéro 1 mondial. En théorie.",
	"Une RX 6600, un lit de camp, et l'AGI d'ici vendredi.",
	"Nos modèles sont entraînés sur des données éthiques (selon nos modèles).",
	"Hébergé chez Alibubba Cloud ULTRA PRO MAX. Que pourrait-il arriver ?",
	"Overfit Inc. : nous battons tous les benchmarks que nous avons écrits.",
	"Notre courbe de validation remonte. C'est voulu. C'est le logo.",
	"Nos robots font le ménage. Parfois même dans la base de données.",
	"Notre assistant vit dans un porte-clés. Il dit que c'est cosy.",
]

var _slots_box: VBoxContainer
var _continue: Button
var _tagline: Label
var _logo: TextureRect
var _card: PanelContainer


func _init() -> void:
	name = "TitleScreen"
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_child(TitleBackdrop.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	rows.custom_minimum_size = Vector2(580, 0)
	center.add_child(rows)
	_logo = TextureRect.new()
	_logo.name = "Logo"
	_logo.texture = UiKit.LOGO_WORDMARK
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(580, 127)
	rows.add_child(_logo)
	_tagline = UiKit.label("", 17, UiKit.TEXT_MUTED)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(_tagline)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	rows.add_child(gap)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiKit.glass(20, 22))
	rows.add_child(_card)
	var buttons: VBoxContainer = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	_card.add_child(buttons)
	_continue = _big_button("Continuer", true, "ContinueButton")
	buttons.add_child(_continue)
	var fresh: Button = _big_button("Nouvelle partie", false, "NewGameButton")
	fresh.pressed.connect(func() -> void:
		visible = false
		new_game_requested.emit())
	buttons.add_child(fresh)
	var sandbox: Button = _big_button("Mode Sandbox  ·  argent illimité", false, "SandboxButton")
	sandbox.tooltip_text = "Un milliard d'euros, tous les paliers, ni faillite ni objectifs."
	sandbox.add_theme_color_override("font_color", UiKit.GOLD)
	sandbox.add_theme_color_override("font_hover_color", UiKit.GOLD.lightened(0.3))
	sandbox.pressed.connect(func() -> void:
		visible = false
		sandbox_requested.emit())
	buttons.add_child(sandbox)
	_slots_box = VBoxContainer.new()
	_slots_box.add_theme_constant_override("separation", 6)
	buttons.add_child(_slots_box)
	if OS.get_name() != "Web":
		var quit: Button = _big_button("Quitter", false, "QuitButton")
		quit.custom_minimum_size = Vector2(0, 42)
		quit.add_theme_color_override("font_color", UiKit.TEXT_MUTED)
		quit.pressed.connect(func() -> void: get_tree().quit())
		buttons.add_child(quit)
	var footer: Label = UiKit.label(BuildInfo.display_label(), 13, UiKit.TEXT_FAINT)
	footer.name = "Footer"
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	footer.offset_left = 24
	footer.offset_top = -36
	footer.offset_bottom = -14
	add_child(footer)
	add_child(TitleNews.create())


## Affiche l'écran avec l'état des emplacements de sauvegarde.
func open(slots: SaveSlots, data: GameData, tagline_index: int) -> void:
	_tagline.text = TAGLINES[posmod(tagline_index, TAGLINES.size())]
	for connection: Dictionary in _continue.pressed.get_connections():
		_continue.pressed.disconnect(connection["callable"] as Callable)
	var latest: int = slots.latest()
	_continue.disabled = latest == 0
	_continue.text = "Continuer  ·  emplacement %d" % latest if latest > 0 else "Continuer"
	if latest > 0:
		_continue.pressed.connect(_request_load.bind(latest))
	OsStyle.clear(_slots_box)
	for slot: int in range(1, SaveSlots.SLOT_COUNT + 1):
		var summary: String = slots.summary(slot, data)
		if summary.is_empty():
			continue
		var button: Button = UiKit.menu_button("Charger %d  ·  %s" % [slot, summary], false, 38)
		button.name = "Load_%d" % slot
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", UiKit.TEXT_MUTED)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_request_load.bind(slot))
		_slots_box.add_child(button)
	visible = true
	_animate_in.call_deferred()


func _animate_in() -> void:
	UiKit.reveal(_logo, 0.0, 0.9)
	UiKit.reveal(_tagline, 0.15)
	UiKit.reveal(_card, 0.3)


func _request_load(slot: int) -> void:
	visible = false
	load_requested.emit(slot)


func _big_button(text: String, primary: bool, node_name: String) -> Button:
	var button: Button = UiKit.menu_button(text, primary)
	button.name = node_name
	return button
