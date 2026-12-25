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

const MENU_WIDTH: float = 620.0

var _slots_box: VBoxContainer
var _continue: Button
var _tagline: Label
var _logo: TextureRect
var _card: PanelContainer
var _center: CenterContainer


func _init() -> void:
	name = "TitleScreen"
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_child(TitleBackdrop.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_center = center
	center.resized.connect(_clear_news)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	rows.custom_minimum_size = Vector2(MENU_WIDTH, 0)
	center.add_child(rows)
	_logo = TextureRect.new()
	_logo.name = "Logo"
	_logo.texture = UiKit.LOGO_WORDMARK
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(580, 127)
	rows.add_child(_logo)
	_tagline = UiKit.label("", 20, UiKit.TEXT_MUTED)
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
	# Sur un petit écran (téléphone, casque), la liste défile.
	_card.add_child(FittedScroll.create(buttons, 290.0))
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
	if VrLaunch.is_available():
		var in_headset: bool = VrLaunch.is_requested()
		var switch: Button = _big_button("Retirer le casque  ·  jouer sur l'écran" if in_headset else "Jouer en VR  ·  casque relié au PC", false, "VrButton")
		switch.tooltip_text = "Le jeu redémarre. Les sauvegardes sont les mêmes."
		switch.pressed.connect(func() -> void: VrLaunch.restart(get_tree(), not in_headset))
		buttons.add_child(switch)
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
		_slots_box.add_child(_slot_button(slot, summary))
	visible = true
	_animate_in.call_deferred()


## Bouton d'un emplacement : un médaillon numéroté, « Charger » et le résumé
## de la partie sur deux lignes.
func _slot_button(slot: int, summary: String) -> Button:
	var button: Button = UiKit.menu_button("", false, 60)
	button.name = "Load_%d" % slot
	button.tooltip_text = "Charger %d  ·  %s" % [slot, summary]
	button.pressed.connect(_request_load.bind(slot))
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margin)
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(line)
	line.add_child(OsGlyphBadge.create(&"", UiKit.VIOLET, 40, true, str(slot)))
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	texts.add_child(UiKit.label("Charger l'emplacement %d" % slot, 16, UiKit.TEXT, UiKit.FONT_BOLD))
	var detail: Label = UiKit.label(summary, 13, UiKit.TEXT_MUTED)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail.clip_text = true
	texts.add_child(detail)
	return button


## Écran étroit : le menu se décale pour ne pas passer sous les nouveautés.
func _clear_news() -> void:
	var width: float = _center.get_viewport_rect().size.x
	var beside: float = TitleNews.WIDTH + 40.0
	_center.offset_right = -beside if width < MENU_WIDTH + beside * 2.0 else 0.0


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
