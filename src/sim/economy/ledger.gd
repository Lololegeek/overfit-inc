class_name Ledger
extends RefCounted
## Grand livre de l'entreprise : trésorerie et historique des transactions.
##
## Tous les montants sont des entiers en centimes : pas de dérive d'arrondi,
## même après des années de facturation. Le solde peut devenir négatif ;
## c'est le module de faillite qui décide quoi en faire.
## L'historique est borné pour garder la mémoire et les sauvegardes stables : il est
## ramené à MAX_HISTORY lignes dès qu'il dépasse MAX_HISTORY + HISTORY_TRIM_SLACK,
## pour amortir le coût de la copie au lieu de la payer à chaque transaction.

const MAX_HISTORY: int = 5000
const HISTORY_TRIM_SLACK: int = 500

var _balance_cents: int = 0
var _transactions: Array[Transaction] = []


func _init(opening_balance_cents: int = 0) -> void:
	_balance_cents = opening_balance_cents


func balance_cents() -> int:
	return _balance_cents


func can_afford(amount_cents: int) -> bool:
	return amount_cents <= _balance_cents


## Encaisse un montant strictement positif.
func credit(amount_cents: int, category: StringName, label: String, tick: int) -> Transaction:
	assert(amount_cents > 0, "Un crédit doit être positif.")
	return _record(amount_cents, category, label, tick)


## Débite un montant strictement positif (enregistré en négatif).
func debit(amount_cents: int, category: StringName, label: String, tick: int) -> Transaction:
	assert(amount_cents > 0, "Un débit doit être positif.")
	return _record(-amount_cents, category, label, tick)


## Copie de l'historique, du plus ancien au plus récent.
func transactions() -> Array[Transaction]:
	return _transactions.duplicate()


## Somme des montants d'une catégorie entre deux ticks (from inclus, to exclu).
func total_for(category: StringName, from_tick: int, to_tick: int) -> int:
	var total: int = 0
	for entry: Transaction in _transactions:
		if entry.category == category and entry.tick >= from_tick and entry.tick < to_tick:
			total += entry.amount_cents
	return total


## Solde net (entrées - sorties) entre deux ticks (from inclus, to exclu).
func net_between(from_tick: int, to_tick: int) -> int:
	var total: int = 0
	for entry: Transaction in _transactions:
		if entry.tick >= from_tick and entry.tick < to_tick:
			total += entry.amount_cents
	return total


func to_dict() -> Dictionary:
	var entries: Array[Dictionary] = []
	for entry: Transaction in _transactions:
		entries.append(entry.to_dict())
	return {"balance_cents": _balance_cents, "transactions": entries}


static func from_dict(data: Dictionary) -> Ledger:
	var ledger: Ledger = Ledger.new(int(data.get("balance_cents", 0)))
	var entries: Variant = data.get("transactions", [])
	if entries is Array:
		for entry: Variant in entries as Array:
			if entry is Dictionary:
				ledger._transactions.append(Transaction.from_dict(entry as Dictionary))
	return ledger


func _record(amount_cents: int, category: StringName, label: String, tick: int) -> Transaction:
	var entry: Transaction = Transaction.new(amount_cents, category, label, tick)
	_balance_cents += amount_cents
	_transactions.append(entry)
	if _transactions.size() > MAX_HISTORY + HISTORY_TRIM_SLACK:
		_transactions = _transactions.slice(_transactions.size() - MAX_HISTORY)
	return entry
