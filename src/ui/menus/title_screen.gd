class_name TitleScreen
extends CanvasLayer
## Écran titre : continuer la dernière partie, en commencer une, charger un
## emplacement ou quitter.

signal new_game_requested
signal sandbox_requested
signal load_requested(slot: int)

const TAGLINES: PackedStringArray = [
	"Du garage au numéro 1 mondial. En théorie.",
	"Une RX 6600, un lit de camp, et l'AGI d'ici vendredi.",
	"Nos modèles sont entraînés sur des données éthiques (selon nos modèles).",
	"Hébergé chez Alibubba Cloud ULTRA PRO MAX. Que pourrait-il arriver ?",
	"Overfit Inc. : nous battons tous les benchmarks que nous avons écrits.",
]

var _slots_box: VBoxContainer
var _continue: Button
var _tagline: Label


func _init() -> void:
	name = "TitleScreen"
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.035, 0.05, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var rows: VBoxContainer = OsStyle.column(12)
	rows.custom_minimum_size = Vector2(560, 0)
	center.add_child(rows)
	var title: Label = OsStyle.label("Overfit Inc.", 56, OsStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_tagline = OsStyle.label("", OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED, true)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_tagline)
	_continue = _big_button("Continuer", true, "ContinueButton")
	rows.add_child(_continue)
	var fresh: Button = _big_button("Nouvelle partie", false, "NewGameButton")
	fresh.pressed.connect(func() -> void:
		visible = false
		new_game_requested.emit())
	rows.add_child(fresh)
	var sandbox: Button = _big_button("Mode Sandbox · argent illimité", false, "SandboxButton")
	sandbox.tooltip_text = "Un milliard d'euros, tous les paliers, ni faillite ni objectifs."
	sandbox.pressed.connect(func() -> void:
		visible = false
		sandbox_requested.emit())
	rows.add_child(sandbox)
	_slots_box = OsStyle.column(6)
	rows.add_child(_slots_box)
	if OS.get_name() != "Web":
		var quit: Button = _big_button("Quitter", false, "QuitButton")
		quit.pressed.connect(func() -> void: get_tree().quit())
		rows.add_child(quit)


## Affiche l'écran avec l'état des emplacements de sauvegarde.
func open(slots: SaveSlots, data: GameData, tagline_index: int) -> void:
	_tagline.text = TAGLINES[posmod(tagline_index, TAGLINES.size())]
	for connection: Dictionary in _continue.pressed.get_connections():
		_continue.pressed.disconnect(connection["callable"] as Callable)
	var latest: int = slots.latest()
	_continue.disabled = latest == 0
	_continue.text = "Continuer (emplacement %d)" % latest if latest > 0 else "Continuer"
	if latest > 0:
		_continue.pressed.connect(_request_load.bind(latest))
	OsStyle.clear(_slots_box)
	for slot: int in range(1, SaveSlots.SLOT_COUNT + 1):
		var summary: String = slots.summary(slot, data)
		if summary.is_empty():
			continue
		var button: Button = OsStyle.button("Charger %d · %s" % [slot, summary])
		button.name = "Load_%d" % slot
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.pressed.connect(_request_load.bind(slot))
		_slots_box.add_child(button)
	visible = true


func _request_load(slot: int) -> void:
	visible = false
	load_requested.emit(slot)


func _big_button(text: String, primary: bool, node_name: String) -> Button:
	var button: Button = OsStyle.button(text, primary)
	button.name = node_name
	button.custom_minimum_size = Vector2(0, 46)
	return button
