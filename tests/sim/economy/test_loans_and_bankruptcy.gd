extends GutTest
## Prêts bancaires et faillite.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 99)


func test_loan_catalog_has_three_loans() -> void:
	assert_eq(_data.loans.size(), 3)
	var small: LoanOffer = _data.loans.find(&"small")
	assert_gt(small.total_due_cents(), small.amount_cents, "Les intérêts existent.")
	assert_true(small.daily_payment_cents() * small.days >= small.total_due_cents())


func test_taking_a_loan_credits_the_account_once() -> void:
	var small: LoanOffer = _data.loans.find(&"small")
	var balance: int = _company.ledger.balance_cents()
	assert_eq(_company.take_loan(&"small", 0), "")
	assert_eq(_company.ledger.balance_cents(), balance + small.amount_cents)
	assert_true(_company.loans.has_loan(&"small"))
	assert_ne(_company.take_loan(&"small", 0), "", "Un seul prêt de chaque sorte.")


func test_big_loan_needs_reputation() -> void:
	var big: LoanOffer = _data.loans.find(&"big")
	assert_gt(big.min_reputation, _company.reputation.value())
	assert_ne(_company.take_loan(&"big", 0), "")
	assert_false(_company.loans.has_loan(&"big"))


func test_loan_is_repaid_with_interest_then_disappears() -> void:
	var book: LoanBook = LoanBook.new()
	var ledger: Ledger = Ledger.new(0)
	var small: LoanOffer = _data.loans.find(&"small")
	book.take(small, 50.0, ledger, 0)
	for day: int in small.days:
		book.pay_day(ledger, day, DayReport.new())
	assert_false(book.has_loan(&"small"))
	assert_eq(ledger.balance_cents(), small.amount_cents - small.total_due_cents())
	assert_eq(book.outstanding_cents(), 0)


func test_bankruptcy_comes_after_the_grace_period() -> void:
	var bankruptcy: Bankruptcy = Bankruptcy.new(3)
	assert_false(bankruptcy.check(-1))
	assert_false(bankruptcy.check(-1))
	assert_false(bankruptcy.check(-1))
	assert_eq(bankruptcy.days_left(), 0)
	assert_true(bankruptcy.check(-1))
	assert_true(bankruptcy.is_bankrupt())
	assert_false(bankruptcy.check(-1), "La faillite n'est annoncée qu'une fois.")


func test_getting_back_in_the_green_resets_the_count() -> void:
	var bankruptcy: Bankruptcy = Bankruptcy.new(3)
	bankruptcy.check(-1)
	bankruptcy.check(-1)
	bankruptcy.check(5)
	assert_eq(bankruptcy.days_in_red, 0)
	assert_eq(bankruptcy.days_left(), 3)


func test_company_goes_bankrupt_and_stops_renting() -> void:
	_company.ledger.debit(_company.ledger.balance_cents() + 1_000_00, &"test", "Gros trou", 0)
	var bankrupt_day: int = -1
	for day: int in _data.economy.bankruptcy_grace_days + 2:
		var report: DayReport = _company.end_day(day, (day + 1) * 1440)
		if report.bankrupt:
			bankrupt_day = day
	assert_eq(bankrupt_day, _data.economy.bankruptcy_grace_days)
	assert_true(_company.is_bankrupt())
	assert_ne(_company.rent_server(&"alibubba_discovery", 0, 0), "")
	assert_ne(_company.take_loan(&"small", 0), "")
