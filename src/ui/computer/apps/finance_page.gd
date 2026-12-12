class_name FinancePage
extends OsAppPage
## Page Finances : trésorerie, réputation, prévision journalière, alerte de
## faillite, prêts, bilan de la veille et dernières transactions.

const RECENT_TRANSACTIONS: int = 12


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var stats: GridContainer = GridContainer.new()
	stats.columns = 5
	stats.add_theme_constant_override("h_separation", 10)
	var revenue: int = company.daily_revenue_cents()
	var costs: int = company.daily_costs_cents()
	stats.add_child(_stat("Trésorerie", Money.format(company.ledger.balance_cents()),
			OsStyle.SUCCESS if company.ledger.balance_cents() >= 0 else OsStyle.DANGER))
	stats.add_child(_stat("Réputation", "%.0f · %s" % [company.reputation.value(), company.reputation.label()], OsStyle.ACCENT))
	stats.add_child(_stat("Palier", company.tier.current(_session.data.tiers).name, OsStyle.WARNING))
	stats.add_child(_stat("Revenu prévu / jour", Money.format(revenue), OsStyle.TEXT))
	stats.add_child(_stat("Charges / jour", Money.format(costs), OsStyle.TEXT))
	add_child(stats)
	add_child(OsStyle.label("Solde prévu par jour si tous les SLA tiennent : %s (loyer, électricité, serveurs loués, prêts)" % Money.format_signed(revenue - costs),
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	if company.bankruptcy.days_in_red > 0:
		add_child(OsStyle.label("Trésorerie dans le rouge depuis %d jour%s : faillite si elle l'est encore dans %d soir%s." % [
			company.bankruptcy.days_in_red, "s" if company.bankruptcy.days_in_red > 1 else "",
			company.bankruptcy.days_left() + 1, "s" if company.bankruptcy.days_left() > 0 else ""],
			OsStyle.SIZE_BODY, OsStyle.DANGER, true))
	add_child(_tier_card(company))
	add_child(_loans_card())
	add_child(_report_card())
	add_child(_transactions_card())


func _stat(title: String, value: String, color: Color) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rows: VBoxContainer = OsStyle.column(2)
	rows.add_child(OsStyle.label(title, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	rows.add_child(OsStyle.label(value, OsStyle.SIZE_TITLE, color))
	card.add_child(rows)
	return card


func _tier_card(company: Company) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Tier"
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	var tiers: TierCatalog = _session.data.tiers
	var current: TierDef = company.tier.current(tiers)
	rows.add_child(OsStyle.label("Palier : %s" % current.name, OsStyle.SIZE_BODY))
	rows.add_child(OsStyle.label(current.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var next: TierDef = company.tier.next(tiers)
	if next == null:
		rows.add_child(OsStyle.label("Sommet atteint. Il ne reste plus qu'à racheter ClosedMind.", OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
		return card
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = next.min_cash_cents
	bar.value = clampi(company.ledger.balance_cents(), 0, next.min_cash_cents)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	rows.add_child(bar)
	rows.add_child(OsStyle.label("Prochain palier : %s, dès %s en trésorerie. %s" % [next.name, Money.format(next.min_cash_cents),
			next.unlock_text], OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	return card


func _loans_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Loans"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var company: Company = _session.company
	rows.add_child(OsStyle.label("Prêts", OsStyle.SIZE_BODY))
	for loan: Loan in company.loans.loans():
		rows.add_child(OsStyle.label("%s : reste %s, %s prélevés chaque soir" % [loan.name,
				Money.format(loan.remaining_cents), Money.format(loan.next_payment_cents())], OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	for offer: LoanOffer in _session.data.loans.all():
		var line: HBoxContainer = OsStyle.row()
		var info: VBoxContainer = OsStyle.column(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(OsStyle.label("%s · %s : %s sur %d jours, %.0f %% d'intérêts (%s / jour)" % [offer.lender, offer.name,
				Money.format(offer.amount_cents), offer.days, offer.interest_pct, Money.format(offer.daily_payment_cents())],
				OsStyle.SIZE_SMALL, OsStyle.TEXT, true))
		info.add_child(OsStyle.label(offer.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
		line.add_child(info)
		var borrow: Button = OsStyle.button("Emprunter")
		borrow.name = "Borrow_%s" % offer.id
		borrow.disabled = company.loans.has_loan(offer.id) or company.reputation.value() < offer.min_reputation
		if company.reputation.value() < offer.min_reputation:
			borrow.tooltip_text = "Réputation %.0f requise." % offer.min_reputation
		borrow.pressed.connect(func() -> void:
			var error: String = _session.take_loan(offer.id)
			message.emit(error if not error.is_empty() else "%s versés. Dépensez-les sagement (ou pas)." % Money.format(offer.amount_cents),
					not error.is_empty()))
		line.add_child(borrow)
		rows.add_child(line)
	return card


func _report_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	var report: DayReport = _session.last_report
	if report == null:
		rows.add_child(OsStyle.label("Bilan de la veille", OsStyle.SIZE_BODY))
		rows.add_child(OsStyle.label("Premier jour : rien à déclarer, à part l'optimisme.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
		return card
	rows.add_child(OsStyle.label("Bilan du jour %d : %s" % [report.day + 1, report.headline()], OsStyle.SIZE_BODY))
	for line: String in report.lines:
		rows.add_child(OsStyle.label(line, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	return card


func _transactions_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	rows.add_child(OsStyle.label("Dernières transactions", OsStyle.SIZE_BODY))
	var entries: Array[Transaction] = _session.company.ledger.transactions()
	if entries.is_empty():
		rows.add_child(OsStyle.label("Aucune transaction pour l'instant.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	var first: int = maxi(0, entries.size() - RECENT_TRANSACTIONS)
	for i: int in range(entries.size() - 1, first - 1, -1):
		var entry: Transaction = entries[i]
		var line: HBoxContainer = OsStyle.row()
		line.add_child(OsStyle.label(GameClock.new(entry.tick).format(), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
		line.add_child(OsStyle.label(entry.label, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
		line.add_child(OsStyle.spacer())
		line.add_child(OsStyle.label(Money.format_signed(entry.amount_cents), OsStyle.SIZE_SMALL,
				OsStyle.SUCCESS if entry.is_income() else OsStyle.DANGER))
		rows.add_child(line)
	return card
