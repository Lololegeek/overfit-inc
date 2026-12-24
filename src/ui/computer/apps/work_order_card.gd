class_name WorkOrderCard
extends RefCounted
## Carte d'un montage en attente sur l'établi : où il en est, ce qu'il reste à
## faire, et le bouton pour renvoyer les pièces.


static func create(session: GameSession, order: WorkOrder, color: Color, on_message: Callable) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(color)
	card.name = "Order_%d" % order.id
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	var title: Label = OsStyle.label(order.title, OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	if session.company.workshop.active() == order:
		header.add_child(UiKit.pill("sur l'établi", OsStyle.SUCCESS, OsStyle.SIZE_TINY))
	else:
		var bring: Button = OsStyle.button("Mettre sur l'établi")
		bring.name = "Bring_%d" % order.id
		bring.pressed.connect(func() -> void: session.bring_order(order.id))
		header.add_child(bring)
	var cancel: Button = OsStyle.button("Renvoyer (%s)" % Money.format(roundi(order.price_cents * order.settings.cancel_ratio)))
	cancel.name = "Cancel_%d" % order.id
	cancel.pressed.connect(func() -> void:
		var error: String = session.cancel_order(order.id)
		on_message.call(error if not error.is_empty() else "Pièces renvoyées. Le livreur ne vous regarde plus dans les yeux.", not error.is_empty()))
	header.add_child(cancel)
	rows.add_child(header)
	rows.add_child(OsMeter.create("Montage", "%d %%" % roundi(order.progress() * 100.0), order.progress(), color, 0.0, 1.0))
	rows.add_child(OsStyle.label(BenchHud.hint_for(order), OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return card
