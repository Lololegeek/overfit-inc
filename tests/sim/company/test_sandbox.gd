extends GutTest
## Mode Sandbox : argent illimité, tous les paliers, ni faillite ni objectifs.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _sandbox() -> Company:
	var company: Company = Company.create(_data, 5)
	company.enable_sandbox(0)
	company.open_first_day(0)
	return company


func test_sandbox_starts_rich_at_the_top_tier() -> void:
	var company: Company = _sandbox()
	assert_true(company.sandbox)
	assert_eq(company.ledger.balance_cents(), Company.SANDBOX_CASH_CENTS)
	assert_eq(company.tier.index, _data.tiers.size() - 1)


func test_sandbox_refills_the_cash_and_never_goes_bankrupt() -> void:
	var company: Company = _sandbox()
	company.ledger.debit(Company.SANDBOX_CASH_CENTS + 500_000_00, &"test", "Folie des grandeurs", 0)
	for day: int in 10:
		var report: DayReport = company.end_day(day, (day + 1) * 1440)
		assert_false(report.bankrupt)
		assert_true(report.goals_completed.is_empty())
	assert_eq(company.ledger.balance_cents(), Company.SANDBOX_CASH_CENTS)
	assert_false(company.is_bankrupt())
	assert_eq(company.goals.completed, 0)


func test_sandbox_survives_a_save() -> void:
	var company: Company = _sandbox()
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(company), _data)
	assert_true(restored.sandbox)
	assert_false(CompanyCodec.decode(CompanyCodec.encode(Company.create(_data, 6)), _data).sandbox)
