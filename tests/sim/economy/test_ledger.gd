extends GutTest


func test_opening_balance() -> void:
	assert_eq(Ledger.new(150_000).balance_cents(), 150_000)


func test_credit_and_debit_update_balance() -> void:
	var ledger: Ledger = Ledger.new(10_000)
	ledger.credit(2_550, &"contract", "Contrat Startup", 10)
	ledger.debit(1_000, &"rental", "Location GPU", 20)
	assert_eq(ledger.balance_cents(), 11_550)


func test_debit_is_recorded_as_negative() -> void:
	var ledger: Ledger = Ledger.new()
	var entry: Transaction = ledger.debit(500, &"power", "Électricité", 0)
	assert_eq(entry.amount_cents, -500)
	assert_false(entry.is_income())


func test_balance_can_go_negative() -> void:
	var ledger: Ledger = Ledger.new(100)
	ledger.debit(300, &"rental", "Location", 0)
	assert_eq(ledger.balance_cents(), -200)
	assert_false(ledger.can_afford(1))


func test_can_afford() -> void:
	var ledger: Ledger = Ledger.new(1_000)
	assert_true(ledger.can_afford(1_000))
	assert_false(ledger.can_afford(1_001))


func test_total_for_filters_category_and_window() -> void:
	var ledger: Ledger = Ledger.new()
	ledger.credit(100, &"contract", "A", 5)
	ledger.credit(200, &"contract", "B", 15)
	ledger.debit(50, &"power", "C", 15)
	ledger.credit(400, &"contract", "D", 30)
	assert_eq(ledger.total_for(&"contract", 0, 30), 300, "La borne de fin est exclue.")
	assert_eq(ledger.total_for(&"power", 0, 100), -50)
	assert_eq(ledger.net_between(10, 20), 150)


func test_cents_do_not_drift() -> void:
	var ledger: Ledger = Ledger.new()
	for i: int in 1000:
		ledger.credit(10, &"contract", "1 centime x10", i)
	assert_eq(ledger.balance_cents(), 10_000)


func test_history_is_bounded() -> void:
	var ledger: Ledger = Ledger.new()
	var count: int = Ledger.MAX_HISTORY + Ledger.HISTORY_TRIM_SLACK + 1
	for i: int in count:
		ledger.credit(1, &"contract", "x", i)
	var history: Array[Transaction] = ledger.transactions()
	assert_eq(history.size(), Ledger.MAX_HISTORY)
	assert_eq(history[0].tick, count - Ledger.MAX_HISTORY, "Les plus anciennes lignes sont retirées en premier.")
	assert_eq(ledger.balance_cents(), count, "Le solde reste exact.")


func test_history_never_exceeds_max_plus_slack() -> void:
	var ledger: Ledger = Ledger.new()
	for i: int in Ledger.MAX_HISTORY * 3:
		ledger.credit(1, &"contract", "x", i)
		if ledger.transactions().size() > Ledger.MAX_HISTORY + Ledger.HISTORY_TRIM_SLACK:
			fail_test("Historique trop long au tick %d" % i)
			return
	pass_test("Historique toujours borné.")


func test_round_trip_through_json() -> void:
	var ledger: Ledger = Ledger.new(5_000)
	ledger.credit(1_234, &"contract", "Contrat", 3)
	ledger.debit(567, &"power", "Électricité", 4)
	var data: Dictionary = JSON.parse_string(JSON.stringify(ledger.to_dict()))
	var restored: Ledger = Ledger.from_dict(data)
	assert_eq(restored.balance_cents(), ledger.balance_cents())
	assert_eq(restored.transactions().size(), 2)
	assert_eq(restored.transactions()[1].category, &"power")
	assert_eq(restored.transactions()[1].amount_cents, -567)
