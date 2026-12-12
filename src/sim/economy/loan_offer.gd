class_name LoanOffer
extends RefCounted
## Prêt proposé par une banque (data/loans.json) : montant, durée et intérêts.

const CENTS_PER_EURO: int = 100

var id: StringName
var name: String
var lender: String
var amount_cents: int
var days: int
var interest_pct: float
var min_reputation: float
var flavor_text: String


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> LoanOffer:
	var offer: LoanOffer = LoanOffer.new()
	offer.id = StringName(reader.read_string(data, "id", context))
	offer.name = reader.read_string(data, "name", context)
	offer.lender = reader.read_string(data, "lender", context)
	offer.amount_cents = roundi(reader.read_float(data, "amount_eur", context, 1.0) * CENTS_PER_EURO)
	offer.days = reader.read_int(data, "days", context, 1, 3650)
	offer.interest_pct = reader.read_float(data, "interest_pct", context, 0.0, 500.0)
	offer.min_reputation = reader.read_optional_float(data, "min_reputation", context, 0.0, 0.0, 100.0)
	offer.flavor_text = reader.read_string(data, "flavor_text", context)
	return offer


## Total à rembourser, intérêts compris.
func total_due_cents() -> int:
	return roundi(amount_cents * (1.0 + interest_pct / 100.0))


## Mensualité... ou plutôt « journalité » : remboursement prélevé chaque soir.
func daily_payment_cents() -> int:
	return ceili(float(total_due_cents()) / days)
