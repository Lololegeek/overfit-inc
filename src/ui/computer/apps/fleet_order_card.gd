class_name FleetOrderCard
extends RefCounted
## Carte d'une commande de flotte dans RoboFab : l'offre d'un client (gamme à
## choisir, Accepter, Refuser) ou une commande en cours (jours restants,
## recette, alerte si les robots manquent).

const COLOR: Color = Color(0.98, 0.7, 0.28)


static func create(session: GameSession, order: FleetOrder, on_message: Callable) -> PanelContainer:
	var company: Company = session.company
	var job: RobotJob = session.data.robots.find_job(order.job_id)
	var card: PanelContainer = OsStyle.accent_card(COLOR if order.is_offer() else OsStyle.SUCCESS)
	card.name = "Fleet_%d" % order.id
	var rows: VBoxContainer = OsStyle.column(5)
	card.add_child(rows)
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label(order.client, OsStyle.SIZE_BODY))
	header.add_child(OsStyle.label("%d robots « %s »" % [order.units, job.name if job != null else "?"], OsStyle.SIZE_SMALL,
			OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	header.add_child(OsStyle.label("%s / jour" % Money.format(order.daily_total_cents()), OsStyle.SIZE_SMALL, OsStyle.SUCCESS))
	rows.add_child(header)
	if order.is_offer():
		rows.add_child(OsStyle.label("%d jours · qualité %.0f au moins · prime de %s à la fin · réponse avant le jour %d" % [
				order.days_total, order.min_quality, Money.format(order.bonus_cents), order.expires_day + 1],
				OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
		var why: Label = OsStyle.label("", OsStyle.SIZE_SMALL, OsStyle.WARNING, true)
		why.name = "FleetWhy_%d" % order.id
		rows.add_child(_offer_actions(session, order, on_message, why))
		rows.add_child(why)
		return card
	var line: RobotLine = company.robots.find(order.line_id)
	var done: int = order.days_total - order.days_left
	rows.add_child(OsStyle.label("Gamme « %s » · jour %d sur %d · %s gagnés · prime de %s à la fin" % [
			line.name if line != null else "démontée", done, order.days_total, Money.format(order.earned_cents),
			Money.format(order.bonus_cents)], OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var bar: MeterBar = MeterBar.create(float(done) / float(maxi(order.days_total, 1)), OsStyle.SUCCESS)
	rows.add_child(bar)
	if order.strikes > 0:
		rows.add_child(OsStyle.label("Robots manquants ou cerveau trop faible hier : encore un raté et %s part avec une pénalité." %
				order.client, OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	return card


## `why` dit ce qui manque à la gamme choisie (robots, cerveau, métier).
static func _offer_actions(session: GameSession, order: FleetOrder, on_message: Callable, why: Label) -> HBoxContainer:
	var company: Company = session.company
	var footer: HBoxContainer = OsStyle.row(6)
	var picker: OptionButton = OsStyle.option_button()
	picker.name = "FleetLine_%d" % order.id
	var line_ids: Array[int] = []
	var first_ready: int = -1
	for line: RobotLine in company.robots.lines:
		var reason: String = company.robots.fleet.blocker(company, order, line)
		picker.add_item("« %s » · %d robots%s" % [line.name, line.units, "" if reason.is_empty() else " (pas prête)"])
		line_ids.append(line.id)
		if reason.is_empty() and first_ready < 0:
			first_ready = line_ids.size() - 1
	var explain: Callable = func(index: int) -> void:
		var line: RobotLine = company.robots.find(line_ids[index]) if index >= 0 and index < line_ids.size() else null
		why.text = company.robots.fleet.blocker(company, order, line) if line != null else ""
		why.visible = not why.text.is_empty()
	if not line_ids.is_empty():
		picker.select(maxi(first_ready, 0))
		picker.item_selected.connect(explain)
		footer.add_child(picker)
	explain.call(picker.selected)
	footer.add_child(OsStyle.spacer())
	var accept: Button = OsStyle.button("Accepter", true)
	accept.name = "FleetAccept_%d" % order.id
	accept.disabled = line_ids.is_empty()
	accept.pressed.connect(func() -> void:
		var line_id: int = line_ids[picker.selected] if picker.selected >= 0 else 0
		var error: String = session.accept_fleet_order(order.id, line_id)
		on_message.call(error if not error.is_empty() else "Commande de %s acceptée. Les robots partent avec leur badge visiteur." % order.client,
				not error.is_empty()))
	footer.add_child(accept)
	var decline: Button = OsStyle.button("Refuser")
	decline.name = "FleetDecline_%d" % order.id
	decline.pressed.connect(func() -> void:
		var error: String = session.decline_fleet_order(order.id)
		on_message.call(error if not error.is_empty() else "Offre de %s refusée. Ils trouveront bien des robots moins bien." % order.client,
				not error.is_empty()))
	footer.add_child(decline)
	return footer
