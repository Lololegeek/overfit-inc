class_name VictoryOverlay
extends CanvasLayer
## Écran de victoire : Overfit Inc. finit une saison numéro 1 mondial. On peut
## continuer en mode libre ou recommencer.

signal continue_requested
signal restart_requested

var _summary: Label


func _init() -> void:
	name = "VictoryOverlay"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.06, 0.9)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var rows: VBoxContainer = OsStyle.column(14)
	rows.custom_minimum_size = Vector2(660, 0)
	center.add_child(rows)
	var title: Label = OsStyle.label("Numéro 1 mondial", 44, OsStyle.SUCCESS)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_summary = OsStyle.label("", OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_summary)
	var keep_going: Button = OsStyle.button("Continuer en mode libre", true)
	keep_going.name = "ContinueButton"
	keep_going.custom_minimum_size = Vector2(0, 48)
	keep_going.pressed.connect(func() -> void:
		visible = false
		continue_requested.emit())
	rows.add_child(keep_going)
	var restart: Button = OsStyle.button("Nouvelle partie")
	restart.name = "RestartButton"
	restart.custom_minimum_size = Vector2(0, 40)
	restart.pressed.connect(func() -> void: restart_requested.emit())
	rows.add_child(restart)


func show_victory(company: Company, day: int) -> void:
	_summary.text = "Jour %d : Overfit Inc. finit la saison en tête du classement général, devant ClosedMind et tous les grands labos.\n\nTrésorerie : %s · Réputation : %.0f · Contrats terminés : %d\n\nCommuniqué officiel : « Nous avons atteint l'AGI. » (Annonce Générée Incorrectement.) Le garage, lui, est toujours un garage." % [
		day + 1, Money.format(company.ledger.balance_cents()), company.reputation.value(), company.stats.contracts_completed]
	visible = true


func summary_text() -> String:
	return _summary.text
