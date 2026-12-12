class_name LoanBook
extends RefCounted
## Prêts de l'entreprise : on en signe un, il est remboursé chaque soir.
## Un seul prêt de chaque sorte à la fois, la banque n'est pas folle.

var _loans: Array[Loan] = []


func loans() -> Array[Loan]:
	return _loans.duplicate()


func has_loan(offer_id: StringName) -> bool:
	for loan: Loan in _loans:
		if loan.offer_id == offer_id:
			return true
	return false


func outstanding_cents() -> int:
	var total: int = 0
	for loan: Loan in _loans:
		total += loan.remaining_cents
	return total


func daily_payments_cents() -> int:
	var total: int = 0
	for loan: Loan in _loans:
		total += loan.next_payment_cents()
	return total


## Verse le prêt sur le compte. Renvoie une erreur lisible, ou "".
func take(offer: LoanOffer, reputation: float, ledger: Ledger, tick: int) -> String:
	if offer == null:
		return "Prêt inconnu."
	if has_loan(offer.id):
		return "Vous remboursez déjà ce prêt. La banque se souvient de vous."
	if reputation < offer.min_reputation:
		return "Réputation trop faible : %s demande %.0f." % [offer.lender, offer.min_reputation]
	_loans.append(Loan.new(offer))
	ledger.credit(offer.amount_cents, &"loan", "Prêt : %s" % offer.name, tick)
	return ""


## Prélève les remboursements du soir et retire les prêts soldés.
func pay_day(ledger: Ledger, tick: int, report: DayReport) -> void:
	for loan: Loan in _loans.duplicate():
		var amount: int = loan.next_payment_cents()
		if amount > 0:
			ledger.debit(amount, &"loan_payment", "Remboursement : %s" % loan.name, tick)
			report.add_expense(amount, "Remboursement %s : %s" % [loan.name, Money.format_signed(-amount)])
			loan.pay(amount)
		if loan.is_repaid():
			_loans.erase(loan)
			report.lines.append("%s : entièrement remboursé. Le banquier vous sourit." % loan.name)
