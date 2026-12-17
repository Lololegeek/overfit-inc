extends GutTest
## Levées de fonds : hype, conditions, valorisation, dilution, paliers qui
## ignorent l'argent levé, entrée en Bourse, cours de l'action et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 404)
	_company.goals.enabled = false


## Pitche jusqu'au succès (en sautant les délais), pour tester ce qui suit.
func _raise_next(day: int) -> PitchOutcome:
	var round_def: FundingRound = _company.funding.next_round(_data.funding)
	_company.tier.index = maxi(_company.tier.index, round_def.min_tier)
	_company.funding.hype = 100.0
	_company.reputation.change(100.0)
	var investor: Investor = _data.funding.investors_for(round_def.id)[0]
	for attempt: int in 50:
		_company.funding.cooldown_until_day = 0
		var outcome: PitchOutcome = _company.pitch(investor.id, &"serious", day, 0)
		if outcome.success:
			return outcome
	return null


func test_data_loads_rounds_investors_and_styles() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.funding.rounds.size(), 4)
	assert_true(_data.funding.rounds[-1].ipo, "La dernière levée est l'entrée en Bourse.")
	for round_def: FundingRound in _data.funding.rounds:
		assert_false(_data.funding.investors_for(round_def.id).is_empty(), "%s a des investisseurs." % round_def.id)


func test_rounds_wait_for_the_right_tier() -> void:
	_company.tier.index = 0
	assert_eq(_company.funding.blocker(_company, 0), "")
	_raise_next(0)
	_company.tier.index = 0
	_company.funding.cooldown_until_day = 0
	assert_ne(_company.funding.blocker(_company, 0), "", "Pas de seed au palier Garage.")


func test_a_successful_round_pays_dilutes_and_sends_a_mail() -> void:
	var before: int = _company.ledger.balance_cents()
	var mails: int = _company.mailbox.size()
	var outcome: PitchOutcome = _raise_next(0)
	assert_not_null(outcome)
	assert_gt(outcome.raised_cents, 0)
	assert_eq(_company.ledger.balance_cents(), before + outcome.raised_cents)
	assert_almost_eq(_company.funding.ownership, 1.0 - _data.funding.rounds[0].dilution, 0.0001)
	assert_eq(_company.funding.rounds_done(), 1)
	assert_eq(_company.mailbox.size(), mails + 1)
	assert_gt(_company.funding.cooldown_until_day, 0)


func test_raised_money_does_not_count_for_tiers() -> void:
	var outcome: PitchOutcome = _raise_next(0)
	_company.tier.index = 0
	assert_gte(outcome.raised_cents, _data.tiers.at(1).min_cash_cents)
	_company.end_day(0, 0)
	assert_eq(_company.tier.index, 0, "Lever n'est pas gagner.")


func test_investing_and_borrowing_do_not_move_tier_progress() -> void:
	_company.ledger.credit(200_000_00, &"contract", "Gros contrat", 0)
	var start: int = _company.tier_progress_cents()
	_raise_next(0)
	assert_eq(_company.tier_progress_cents(), start, "Lever n'avance pas.")
	assert_eq(_company.take_loan(&"small", 0), "")
	var loan: LoanOffer = _data.loans.find(&"small")
	start -= loan.total_due_cents() - loan.amount_cents
	assert_eq(_company.tier_progress_cents(), start, "Emprunter n'avance pas (les intérêts, eux, comptent).")
	_company.tier.index = maxi(_company.tier.index, _data.infra.find_site(&"warehouse").min_tier)
	assert_eq(_company.buy_site(&"warehouse", 0), "")
	assert_eq(_company.tier_progress_cents(), start, "Investir l'argent levé ne fait pas reculer.")
	assert_gt(_company.stats.invested_cents, 0)
	var restored: CompanyStats = CompanyStats.from_dict(_company.stats.to_dict())
	assert_eq(restored.invested_cents, _company.stats.invested_cents)


func test_hype_and_reputation_raise_the_valuation() -> void:
	var round_def: FundingRound = _data.funding.rounds[0]
	var investor: Investor = _data.funding.investors_for(round_def.id)[0]
	var style: PitchStyle = _data.funding.find_style(&"serious")
	_company.funding.hype = 0.0
	var low: int = _company.funding.valuation_cents(_company, round_def, investor, style)
	_company.funding.hype = 100.0
	assert_gt(_company.funding.valuation_cents(_company, round_def, investor, style), low)
	var buzz: PitchStyle = _data.funding.find_style(&"buzzwords")
	assert_gt(_company.funding.valuation_cents(_company, round_def, investor, buzz),
			_company.funding.valuation_cents(_company, round_def, investor, style))


func test_hype_fades_without_news() -> void:
	_company.funding.hype = 80.0
	for day: int in 10:
		_company.end_day(day, day)
	assert_lt(_company.funding.hype, 80.0)


func test_the_last_round_lists_the_company_and_the_share_moves() -> void:
	for round_def: FundingRound in _data.funding.rounds:
		assert_not_null(_raise_next(0), "%s finit par passer." % round_def.id)
	assert_true(_company.funding.is_public)
	assert_gt(_company.funding.share_price, 0.0)
	assert_ne(_company.funding.blocker(_company, 99), "")
	var first: float = _company.funding.share_price
	for day: int in 5:
		_company.end_day(day, day)
	assert_ne(_company.funding.share_price, first)
	assert_eq(_company.funding.share_history.size(), 6)
	assert_gt(_company.funding.stake_cents(_data.funding), 0)


func test_funding_is_saved_and_restored() -> void:
	_raise_next(0)
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.funding.rounds_done(), 1)
	assert_almost_eq(restored.funding.ownership, _company.funding.ownership, 0.0001)
	assert_eq(restored.funding.raised_total_cents, _company.funding.raised_total_cents)
	assert_almost_eq(restored.funding.hype, _company.funding.hype, 0.0001)
