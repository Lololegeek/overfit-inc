class_name VictoryOverlay
extends CanvasLayer
## Écran de victoire : Overfit Inc. finit une saison numéro 1 mondial. On peut
## continuer en mode libre ou recommencer.

signal continue_requested
signal restart_requested

var _summary: Label
var _career: VBoxContainer


func _init() -> void:
	name = "VictoryOverlay"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_child(TitleBackdrop.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.glass(22, 28, UiKit.GLASS, Color(UiKit.GOLD, 0.5)))
	center.add_child(card)
	var rows: VBoxContainer = OsStyle.column(14)
	rows.custom_minimum_size = Vector2(660, 0)
	card.add_child(rows)
	var emblem: TextureRect = TextureRect.new()
	emblem.texture = UiKit.LOGO_EMBLEM
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(0, 96)
	rows.add_child(emblem)
	var title: Label = UiKit.label("Numéro 1 mondial", 52, UiKit.GOLD, UiKit.FONT_BLACK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_summary = OsStyle.label("", OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_summary)
	_career = OsStyle.column(0)
	rows.add_child(_career)
	var keep_going: Button = UiKit.menu_button("Continuer en mode libre", true)
	keep_going.name = "ContinueButton"
	keep_going.pressed.connect(func() -> void:
		visible = false
		continue_requested.emit())
	rows.add_child(keep_going)
	var restart: Button = UiKit.menu_button("Nouvelle partie", false, 44)
	restart.name = "RestartButton"
	restart.pressed.connect(func() -> void: restart_requested.emit())
	rows.add_child(restart)


func show_victory(company: Company, day: int) -> void:
	_summary.text = "Jour %d : Overfit Inc. finit la saison en tête du classement général, devant ClosedMind et tous les grands labos.\n\nCommuniqué officiel : « Nous avons atteint l'AGI. » (Annonce Générée Incorrectement.) Le garage, lui, est toujours un garage." % [day + 1]
	_fill_career(company)
	visible = true


func _fill_career(company: Company) -> void:
	for child: Node in _career.get_children():
		child.queue_free()
	_career.add_child(CareerCard.build(CareerSummary.of(company), UiKit.GOLD))


func summary_text() -> String:
	return _summary.text
