class_name FundingPage
extends OsAppPage
## Page Pitchr : la hype, la prochaine levée, les investisseurs à convaincre
## (avec la valorisation et les chances de chacun), puis la Bourse.

const COLOR: Color = Color(0.95, 0.4, 0.72)

var _style_id: StringName = &""


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var settings: FundingSettings = _session.data.funding
	var funding: Funding = company.funding
	if settings.find_style(_style_id) == null:
		_style_id = settings.pitch_styles[0].id
	var tiles: Array[Control] = [
		OsStyle.stat_tile("hype", "%.0f / 100" % funding.hype, COLOR),
		OsStyle.stat_tile("capital à vous", "%.1f %%" % (funding.ownership * 100.0)),
		OsStyle.stat_tile("levé au total", Money.format(funding.raised_total_cents), OsStyle.SUCCESS),
	]
	add_child(OsStyle.hero("Pitchr", "Swipez à droite sur l'argent. L'argent levé ne compte pas pour les paliers : il faut quand même gagner des sous.", COLOR, tiles))
	if funding.is_public:
		_market(settings, funding)
	else:
		_next_round(company, settings, funding)
	_history(settings, funding)


func _market(settings: FundingSettings, funding: Funding) -> void:
	add_child(OsStyle.section("Bourse · %s sur le %s" % [settings.ticker, settings.exchange]))
	var card: PanelContainer = OsStyle.accent_card(COLOR)
	card.name = "Market"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	var change: float = 0.0
	if funding.share_history.size() >= 2:
		var previous: float = funding.share_history[funding.share_history.size() - 2]
		change = (funding.share_price - previous) / previous
	var line: HBoxContainer = OsStyle.row()
	line.add_child(OsStyle.label("%s %s" % [settings.ticker, Money.format(roundi(funding.share_price))], OsStyle.SIZE_TITLE))
	line.add_child(OsStyle.label("%+.1f %%" % (change * 100.0), OsStyle.SIZE_BODY, OsStyle.SUCCESS if change >= 0.0 else OsStyle.DANGER))
	line.add_child(OsStyle.spacer())
	line.add_child(OsStyle.label("Capitalisation %s · vos parts %s" % [Money.format(funding.market_cap_cents(settings)),
			Money.format(funding.stake_cents(settings))], OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	rows.add_child(line)
	rows.add_child(ShareChart.build(funding.share_history, OsStyle.SUCCESS if change >= 0.0 else OsStyle.DANGER))
	rows.add_child(OsStyle.label("Le cours suit la hype et la réputation. Et les tweets du stagiaire.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	add_child(card)


func _next_round(company: Company, settings: FundingSettings, funding: Funding) -> void:
	var round_def: FundingRound = funding.next_round(settings)
	add_child(OsStyle.section("Prochaine levée : %s (%.0f %% du capital)" % [round_def.name, round_def.dilution * 100.0]))
	var blocked: String = funding.blocker(company, _session.time.clock.day())
	if not blocked.is_empty():
		var note: Label = OsStyle.label(blocked, OsStyle.SIZE_SMALL, OsStyle.WARNING, true)
		note.name = "Blocked"
		add_child(note)
	var styles: HBoxContainer = OsStyle.row()
	styles.add_child(OsStyle.label("Style du pitch", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	var picker: OptionButton = OsStyle.option_button()
	picker.name = "StylePicker"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i: int in settings.pitch_styles.size():
		picker.add_item(settings.pitch_styles[i].name)
		picker.set_item_metadata(i, settings.pitch_styles[i].id)
		if settings.pitch_styles[i].id == _style_id:
			picker.select(i)
	picker.item_selected.connect(func(index: int) -> void:
		_style_id = picker.get_item_metadata(index) as StringName
		refresh.call_deferred())
	styles.add_child(picker)
	add_child(styles)
	var style: PitchStyle = settings.find_style(_style_id)
	add_child(OsStyle.label(style.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true))
	for investor: Investor in settings.investors_for(round_def.id):
		add_child(_investor_card(company, round_def, investor, style, blocked.is_empty()))


func _investor_card(company: Company, round_def: FundingRound, investor: Investor, style: PitchStyle, open: bool) -> PanelContainer:
	var funding: Funding = company.funding
	var card: PanelContainer = OsStyle.card()
	card.name = "Investor_%s" % investor.id
	var rows: VBoxContainer = OsStyle.column(4)
	card.add_child(rows)
	rows.add_child(OsStyle.label(investor.name, OsStyle.SIZE_BODY))
	rows.add_child(OsStyle.label(investor.description, OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var footer: HBoxContainer = OsStyle.row()
	footer.add_child(OsStyle.label("Valorisation %s · vous levez %s · chances %.0f\u00a0%%" % [
			Money.format(funding.valuation_cents(company, round_def, investor, style)),
			Money.format(funding.raise_cents(company, round_def, investor, style)),
			funding.chance(company, round_def, investor, style) * 100.0], OsStyle.SIZE_SMALL, OsStyle.SUCCESS, true))
	footer.add_child(OsStyle.spacer())
	var button: Button = OsStyle.button("Pitcher", open)
	button.name = "Pitch_%s" % investor.id
	button.disabled = not open
	button.pressed.connect(func() -> void:
		var outcome: PitchOutcome = _session.pitch(investor.id, _style_id)
		if not outcome.error.is_empty():
			message.emit(outcome.error, true)
		elif outcome.success:
			message.emit("C'est signé : %s levés ! %s" % [Money.format(outcome.raised_cents), outcome.text], false)
		else:
			message.emit("Raté. %s" % outcome.text, true))
	footer.add_child(button)
	rows.add_child(footer)
	return card


func _history(settings: FundingSettings, funding: Funding) -> void:
	if funding.rounds_done() == 0:
		return
	add_child(OsStyle.section("Levées bouclées"))
	for i: int in funding.rounds_done():
		add_child(OsStyle.label("✓ %s" % settings.rounds[i].name, OsStyle.SIZE_SMALL, OsStyle.SUCCESS))
