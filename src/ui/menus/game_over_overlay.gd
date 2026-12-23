class_name GameOverOverlay
extends CanvasLayer
## Écran de faillite : la partie est finie, on peut recommencer.

signal restart_requested

var _summary: Label
var _career: VBoxContainer


func _init() -> void:
	name = "GameOverOverlay"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_child(UiKit.dim(0.9))
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiKit.glass(22, 28, UiKit.GLASS, Color(UiKit.PINK, 0.45)))
	center.add_child(card)
	var rows: VBoxContainer = OsStyle.column(14)
	rows.custom_minimum_size = Vector2(620, 0)
	card.add_child(rows)
	# Le logo, éteint : même la courbe de validation a lâché.
	var emblem: TextureRect = TextureRect.new()
	emblem.texture = UiKit.LOGO_EMBLEM
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(0, 88)
	emblem.modulate = Color(0.55, 0.45, 0.5, 0.8)
	rows.add_child(emblem)
	var title: Label = UiKit.label("Faillite", 52, UiKit.PINK, UiKit.FONT_BLACK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_summary = OsStyle.label("", OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_summary)
	_career = OsStyle.column(0)
	rows.add_child(_career)
	var restart: Button = UiKit.menu_button("Recommencer une partie", true)
	restart.name = "RestartButton"
	restart.pressed.connect(func() -> void: restart_requested.emit())
	rows.add_child(restart)


func show_report(report: DayReport, company: Company) -> void:
	_summary.text = "Overfit Inc. ferme ses portes au jour %d, avec %s sur le compte et une réputation de %.0f.\nLe garage sera reloué à une startup de NFT. Le cycle continue." % [
		report.day + 1, Money.format(company.ledger.balance_cents()), company.reputation.value()]
	for child: Node in _career.get_children():
		child.queue_free()
	_career.add_child(CareerCard.build(CareerSummary.of(company), UiKit.PINK))
	_career.add_child(EndingChart.build(company, UiKit.PINK, "Votre trésorerie, jusqu'au dernier euro"))
	visible = true


func summary_text() -> String:
	return _summary.text
