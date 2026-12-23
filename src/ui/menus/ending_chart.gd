class_name EndingChart
extends RefCounted
## Courbe de la trésorerie sur toute la partie, pour les écrans de fin : une
## légende, la courbe en aire, et le point de départ et d'arrivée.

const MAX_DAYS: int = 400


static func build(company: Company, color: Color, caption: String) -> VBoxContainer:
	var box: VBoxContainer = OsStyle.column(4)
	box.name = "EndingChart"
	var top: HBoxContainer = OsStyle.row(8)
	top.add_child(OsStyle.label(caption.to_upper(), OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED))
	top.add_child(OsStyle.spacer())
	var history: PackedFloat32Array = FinancePage.balance_history(company.ledger, MAX_DAYS)
	if history.size() >= 2:
		top.add_child(OsStyle.label("%s → %s" % [Money.format(roundi(history[0] * 100.0)), Money.format(roundi(history[history.size() - 1] * 100.0))],
				OsStyle.SIZE_TINY, color.lightened(0.3)))
	box.add_child(top)
	if history.size() >= 2:
		box.add_child(OsBars.create(history, color, 96, [], true))
	return box
