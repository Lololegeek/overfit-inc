class_name RetailOrderCard
extends RefCounted
## Carte d'une commande de revendeur dans Bidule : l'offre (Accepter,
## Refuser) ou le lot promis, avec le stock qu'il reste à réunir avant la date.

const COLOR: Color = Color(0.48, 0.66, 1.0)


static func create(session: GameSession, order: RetailOrder, on_message: Callable) -> PanelContainer:
	var company: Company = session.company
	var gadget: Gadget = company.store.find_gadget(order.gadget_id)
	var gadget_name: String = gadget.name if gadget != null else "gadget retiré"
	var card: PanelContainer = OsStyle.accent_card(COLOR if not order.accepted else OsStyle.SUCCESS)
	card.name = "Retail_%d" % order.id
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(order.client, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label("%d × %s à %s" % [order.units, gadget_name, Money.format(order.unit_cents)],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label(Money.format(order.total_cents()), OsStyle.SIZE_SMALL, OsStyle.SUCCESS))
	rows.add_child(header)
	var stock: int = gadget.stock if gadget != null else 0
	if not order.accepted:
		rows.add_child(OsStyle.label("À livrer avant le jour %d · réponse avant le jour %d · en stock : %d, en fabrication : %d" % [
				order.due_day + 1, order.expires_day + 1, stock, gadget.building() if gadget != null else 0],
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		var footer: HBoxContainer = OsStyle.row(6)
		footer.add_child(OsStyle.spacer())
		var accept: Button = OsStyle.button("Accepter", true)
		accept.name = "RetailAccept_%d" % order.id
		accept.pressed.connect(func() -> void:
			var error: String = session.accept_retail_order(order.id)
			on_message.call(error if not error.is_empty() else "Lot promis à %s. Il part dès que le stock suffit." % order.client,
					not error.is_empty()))
		footer.add_child(accept)
		var decline: Button = OsStyle.button("Refuser")
		decline.name = "RetailDecline_%d" % order.id
		decline.pressed.connect(func() -> void:
			var error: String = session.decline_retail_order(order.id)
			on_message.call(error if not error.is_empty() else "Offre de %s refusée." % order.client, not error.is_empty()))
		footer.add_child(decline)
		rows.add_child(footer)
		return card
	var days_left: int = order.due_day - session.time.clock.day()
	rows.add_child(OsStyle.label("Part tout seul dès que le stock suffit · %d / %d en stock · encore %d jour%s" % [
			mini(stock, order.units), order.units, maxi(days_left, 0), "s" if days_left > 1 else ""],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	rows.add_child(MeterBar.create(float(mini(stock, order.units)) / float(order.units), OsStyle.SUCCESS))
	if gadget != null and stock + gadget.building() < order.units:
		rows.add_child(OsStyle.label("Il manque %d exemplaires même avec les lots en fabrication : commandez à l'usine (délai de %d jours)." % [
				order.units - stock - gadget.building(), session.data.consumer.gadgets.lead_days], OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	return card
