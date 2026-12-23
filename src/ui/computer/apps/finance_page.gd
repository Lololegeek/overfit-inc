class_name FinancePage
extends OsAppPage
## Page Finances : trésorerie, réputation, prévision journalière, alerte de
## faillite, prêts, bilan de la veille et dernières transactions.

const RECENT_TRANSACTIONS: int = 12


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var revenue: int = company.daily_revenue_cents()
	var costs: int = company.daily_costs_cents()
	var tiles: Array[Control] = [
		OsStyle.stat_tile("trésorerie", Money.format(company.ledger.balance_cents()),
				OsStyle.SUCCESS if company.ledger.balance_cents() >= 0 else OsStyle.DANGER),
		OsStyle.stat_tile("réputation", "%.0f · %s" % [company.reputation.value(), company.reputation.label()], OsStyle.ACCENT),
		OsStyle.stat_tile("palier", company.tier.current(_session.data.tiers).name, OsStyle.WARNING),
		OsStyle.stat_tile("revenu prévu / jour", Money.format(revenue)),
		OsStyle.stat_tile("charges / jour", Money.format(costs)),
	]
	add_child(OsStyle.app_hero(OsApps.BANK, "Votre banquier vous salue. Votre banquier surveille.", tiles))
	add_child(OsStyle.label("Solde prévu par jour si tous les SLA tiennent : %s (loyer, électricité, serveurs loués, prêts)" % Money.format_signed(revenue - costs),
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	if company.bankruptcy.days_in_red > 0:
		add_child(OsStyle.label("Trésorerie dans le rouge depuis %d jour%s : faillite si elle l'est encore dans %d soir%s." % [
			company.bankruptcy.days_in_red, "s" if company.bankruptcy.days_in_red > 1 else "",
			company.bankruptcy.days_left() + 1, "s" if company.bankruptcy.days_left() > 0 else ""],
			OsStyle.SIZE_BODY, OsStyle.DANGER, true))
	add_child(_balance_card(company, revenue, costs))
	add_child(_tier_card(company))
	add_child(_loans_card())
	add_child(_report_card())
	add_child(_transactions_card())


## Courbe de la trésorerie, reconstituée à rebours depuis le solde actuel, et
## les flux du jour (revenus contre charges).
func _balance_card(company: Company, revenue: int, costs: int) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Balance"
	card.add_theme_stylebox_override("panel", OsStyle.panel(Color(0.08, 0.07, 0.15, 0.9), Color(1, 1, 1, 0.1), 18))
	var line: HBoxContainer = OsStyle.row(22)
	card.add_child(line)
	var left: VBoxContainer = OsStyle.column(4)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 2.0
	line.add_child(left)
	left.add_child(OsStyle.label("TRÉSORERIE", OsStyle.SIZE_TINY, OsStyle.TEXT_MUTED))
	var balance: int = company.ledger.balance_cents()
	var amount: Label = OsStyle.label(Money.format(balance), OsStyle.SIZE_HERO, OsStyle.SUCCESS if balance >= 0 else OsStyle.DANGER)
	amount.add_theme_font_override("font", UiKit.FONT_BLACK)
	left.add_child(amount)
	var history: PackedFloat32Array = balance_history(company.ledger, 30)
	if history.size() >= 2:
		left.add_child(OsBars.create(history, OsStyle.SUCCESS if balance >= 0 else OsStyle.DANGER, 120, [], true))
	else:
		left.add_child(OsStyle.label("La courbe se dessine au fil des jours.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	var right: VBoxContainer = OsStyle.column(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(right)
	var biggest: float = float(maxi(maxi(revenue, costs), 1))
	right.add_child(OsMeter.create("Revenus prévus / jour", Money.format(revenue), float(revenue) / biggest, OsStyle.SUCCESS))
	right.add_child(OsMeter.create("Charges / jour", Money.format(costs), float(costs) / biggest, OsStyle.DANGER))
	var net: Label = OsStyle.label("Solde : %s / jour" % Money.format_signed(revenue - costs), OsStyle.SIZE_BODY,
			OsStyle.SUCCESS if revenue >= costs else OsStyle.DANGER)
	net.add_theme_font_override("font", UiKit.FONT_BOLD)
	right.add_child(net)
	return card


## Solde en fin de chacun des `days` derniers jours (en euros), à partir du
## solde actuel en remontant les transactions.
static func balance_history(ledger: Ledger, days: int) -> PackedFloat32Array:
	var entries: Array[Transaction] = ledger.transactions()
	var balance: int = ledger.balance_cents()
	var today: int = GameClock.new(entries[entries.size() - 1].tick).day() if not entries.is_empty() else 0
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(days)
	var index: int = entries.size() - 1
	for back: int in days:
		var day: int = today - back
		result[days - 1 - back] = float(balance) / 100.0
		while index >= 0 and GameClock.new(entries[index].tick).day() >= day:
			balance -= entries[index].amount_cents
			index -= 1
	var first: int = 0
	while first < days - 1 and today - (days - 1 - first) < 0:
		first += 1
	return result.slice(first)


func _tier_card(company: Company) -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(OsStyle.WARNING)
	card.name = "Tier"
	var layout: HBoxContainer = OsStyle.row(20)
	card.add_child(layout)
	var tiers: TierCatalog = _session.data.tiers
	var current: TierDef = company.tier.current(tiers)
	var upcoming: TierDef = company.tier.next(tiers)
	var ratio: float = 1.0 if upcoming == null else clampf(float(company.tier_progress_cents()) / float(maxi(upcoming.min_cash_cents, 1)), 0.0, 1.0)
	layout.add_child(OsRing.create(ratio, "%d %%" % roundi(ratio * 100.0), "PALIER SUIVANT", OsStyle.WARNING, 120))
	var rows: VBoxContainer = OsStyle.column(6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(rows)
	var heading: Label = OsStyle.label("Palier : %s" % current.name, OsStyle.SIZE_TITLE + 2, OsStyle.TEXT, true)
	heading.add_theme_font_override("font", UiKit.FONT_BLACK)
	rows.add_child(heading)
	rows.add_child(OsStyle.label(current.flavor_text, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var next: TierDef = company.tier.next(tiers)
	if next == null:
		rows.add_child(OsStyle.label("Sommet atteint. Il ne reste plus qu'à racheter ClosedMind.", OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
		return card
	rows.add_child(MeterBar.create(clampf(float(company.tier_progress_cents()) / float(maxi(next.min_cash_cents, 1)), 0.0, 1.0), OsStyle.WARNING))
	rows.add_child(OsStyle.label("Prochain palier : %s, dès %s gagnés (vous en êtes à %s). %s" % [next.name,
			Money.format(next.min_cash_cents), Money.format(company.tier_progress_cents()), next.unlock_text],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	rows.add_child(OsStyle.label("Compte : la trésorerie, sans l'argent levé ni les prêts. Ce que vous investissez (labo, lieux, matériel) ne vous fait pas reculer.",
			OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	return card


func _loans_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Loans"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var company: Company = _session.company
	var heading: Label = OsStyle.label("Prêts", OsStyle.SIZE_TITLE, OsStyle.TEXT)
	heading.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(heading)
	for loan: Loan in company.loans.loans():
		rows.add_child(OsStyle.label("%s : reste %s, %s prélevés chaque soir" % [loan.name,
				Money.format(loan.remaining_cents), Money.format(loan.next_payment_cents())], OsStyle.SIZE_SMALL, OsStyle.WARNING, true))
	for offer: LoanOffer in _session.data.loans.all():
		var line: HBoxContainer = OsStyle.row(12)
		line.add_child(OsAvatar.create(offer.lender, 42))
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
	var title: Label = OsStyle.label("Dernières transactions", OsStyle.SIZE_TITLE, OsStyle.TEXT)
	title.add_theme_font_override("font", UiKit.FONT_BOLD)
	rows.add_child(title)
	var entries: Array[Transaction] = _session.company.ledger.transactions()
	if entries.is_empty():
		rows.add_child(OsStyle.label("Aucune transaction pour l'instant.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	var first: int = maxi(0, entries.size() - RECENT_TRANSACTIONS)
	for i: int in range(entries.size() - 1, first - 1, -1):
		var entry: Transaction = entries[i]
		var line: HBoxContainer = OsStyle.row(10)
		var arrow: PanelContainer = UiKit.pill("↑" if entry.is_income() else "↓", OsStyle.SUCCESS if entry.is_income() else OsStyle.DANGER, OsStyle.SIZE_TINY)
		line.add_child(arrow)
		line.add_child(OsStyle.label(GameClock.new(entry.tick).format(), OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
		line.add_child(OsStyle.label(entry.label, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
		line.add_child(OsStyle.spacer())
		line.add_child(OsStyle.label(Money.format_signed(entry.amount_cents), OsStyle.SIZE_SMALL,
				OsStyle.SUCCESS if entry.is_income() else OsStyle.DANGER))
		rows.add_child(line)
	return card
