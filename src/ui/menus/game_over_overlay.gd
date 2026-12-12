class_name GameOverOverlay
extends CanvasLayer
## Écran de faillite : la partie est finie, on peut recommencer.

signal restart_requested

var _summary: Label


func _init() -> void:
	name = "GameOverOverlay"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.03, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var rows: VBoxContainer = OsStyle.column(14)
	rows.custom_minimum_size = Vector2(620, 0)
	center.add_child(rows)
	var title: Label = OsStyle.label("Faillite", 44, OsStyle.DANGER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(title)
	_summary = OsStyle.label("", OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(_summary)
	var restart: Button = OsStyle.button("Recommencer une partie", true)
	restart.name = "RestartButton"
	restart.custom_minimum_size = Vector2(0, 48)
	restart.pressed.connect(func() -> void: restart_requested.emit())
	rows.add_child(restart)


func show_report(report: DayReport, company: Company) -> void:
	_summary.text = "Overfit Inc. ferme ses portes au jour %d, avec %s sur le compte et une réputation de %.0f.\nLe garage sera reloué à une startup de NFT. Le cycle continue." % [
		report.day + 1, Money.format(company.ledger.balance_cents()), company.reputation.value()]
	visible = true


func summary_text() -> String:
	return _summary.text
