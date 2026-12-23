class_name GadgetCard
extends RefCounted
## Carte d'un gadget dans Bidule : sa forme et ses options, l'assistant qui
## vit dedans, son stock, ses ventes, et les boutons pour commander un lot,
## changer le prix ou arrêter la vente.


static func create(session: GameSession, gadget: Gadget, on_message: Callable) -> PanelContainer:
	var settings: GadgetSettings = session.data.consumer.gadgets
	var company: Company = session.company
	var form: GadgetForm = settings.find_form(gadget.form_id)
	var assistant: ConsumerAssistant = company.store.find_assistant(gadget.assistant_id)
	var color: Color = form.color if form != null else OsStyle.TEXT
	var card: PanelContainer = OsStyle.accent_card(color)
	card.name = "Gadget_%d" % gadget.id
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(gadget.name, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label(form.name if form != null else "?", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	var status: String = "En vente" if gadget.on_sale else "Vente arrêtée"
	if gadget.on_sale and gadget.stock == 0:
		status = "Rupture de stock" if gadget.sold_total > 0 else ("À l'usine" if gadget.building() > 0 else "Pas de stock")
	header.add_child(OsStyle.label(status, OsStyle.SIZE_SMALL, OsStyle.SUCCESS if status == "En vente" else OsStyle.WARNING))
	rows.add_child(header)
	var option_names: PackedStringArray = []
	for option_id: StringName in gadget.options:
		var option: GadgetOption = settings.find_option(option_id)
		if option != null:
			option_names.append(option.name.to_lower())
	rows.add_child(OsStyle.label("Stock %d · en fabrication %d · %d vendus (hier %d, demande ≈ %.0f/j) · %s · options : %s" % [
			gadget.stock, gadget.building(), gadget.sold_total, gadget.last_sold, gadget.last_demand,
			("assistant « %s »" % assistant.name) if assistant != null else "plus d'assistant : c'est une brique",
			", ".join(option_names) if not option_names.is_empty() else "aucune"], OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var footer: HBoxContainer = OsStyle.row(6)
	var batches: OptionButton = OsStyle.option_button()
	batches.name = "Batch_%d" % gadget.id
	for units: int in settings.batch_steps:
		batches.add_item("%d pièces · %s" % [units, Money.format(ConsumerMarket.batch_cost_cents(settings, gadget, units))])
	footer.add_child(batches)
	var order: Button = OsStyle.button("Commander", true)
	order.name = "Order_%d" % gadget.id
	order.pressed.connect(func() -> void:
		var units: int = settings.batch_steps[maxi(0, batches.selected)]
		var error: String = session.order_gadgets(gadget.id, units)
		on_message.call(error if not error.is_empty() else "%d × %s commandés à l'%s. Livraison dans %d jours." % [
				units, gadget.name, settings.factory, settings.lead_days], not error.is_empty()))
	footer.add_child(order)
	var steps: Array[int] = GadgetDesk.price_steps_cents(settings, gadget.form_id, gadget.options)
	if not gadget.price_cents in steps:
		steps.append(gadget.price_cents)
		steps.sort()
	var prices: OptionButton = OsStyle.option_button()
	prices.name = "Price_%d" % gadget.id
	for price: int in steps:
		prices.add_item(Money.format(price))
		if price == gadget.price_cents:
			prices.select(prices.item_count - 1)
	prices.item_selected.connect(func(index: int) -> void:
		var error: String = session.set_gadget_price(gadget.id, steps[index])
		on_message.call(error if not error.is_empty() else "%s passe à %s." % [gadget.name, Money.format(steps[index])], not error.is_empty()))
	footer.add_child(prices)
	footer.add_child(OsStyle.spacer())
	var toggle: Button = OsStyle.button("Arrêter la vente" if gadget.on_sale else "Remettre en vente")
	toggle.name = "Toggle_%d" % gadget.id
	toggle.pressed.connect(func() -> void:
		var error: String = session.set_gadget_on_sale(gadget.id, not gadget.on_sale)
		on_message.call(error if not error.is_empty() else ("%s n'est plus en vente." % gadget.name if not gadget.on_sale
				else "%s est de retour en rayon." % gadget.name), not error.is_empty()))
	footer.add_child(toggle)
	var remove: Button = OsStyle.button("Abandonner")
	remove.name = "Remove_%d" % gadget.id
	remove.pressed.connect(func() -> void:
		var error: String = session.remove_gadget(gadget.id)
		on_message.call(error if not error.is_empty() else "%s part au recyclage. Le prototype garde une place sur l'étagère." % gadget.name,
				not error.is_empty()))
	footer.add_child(remove)
	rows.add_child(footer)
	return card
