class_name Loan
extends RefCounted
## Prêt en cours : ce qu'il reste à rembourser, prélevé un peu chaque soir.

var offer_id: StringName
var name: String
var remaining_cents: int
var daily_payment_cents: int


func _init(offer: LoanOffer) -> void:
	offer_id = offer.id
	name = offer.name
	remaining_cents = offer.total_due_cents()
	daily_payment_cents = offer.daily_payment_cents()


func is_repaid() -> bool:
	return remaining_cents <= 0


## Montant prélevé ce soir (le dernier versement peut être plus petit).
func next_payment_cents() -> int:
	return mini(daily_payment_cents, remaining_cents)


func pay(amount_cents: int) -> void:
	remaining_cents = maxi(0, remaining_cents - amount_cents)
