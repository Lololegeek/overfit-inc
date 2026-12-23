extends GutTest
## Briques visuelles d'Overfit OS : initiales des avatars, couleur stable par
## nom, et courbe de trésorerie de la Banque reconstituée à rebours.


func test_initials_take_first_letters_of_two_words() -> void:
	assert_eq(OsAvatar.initials_of("Tonton Gérard"), "TG")
	assert_eq(OsAvatar.initials_of("« Ginette »"), "G")
	assert_eq(OsAvatar.initials_of("Bench Maxxers SAS"), "BM")
	assert_eq(OsAvatar.initials_of(""), "?")


func test_avatar_tint_is_stable_for_a_name() -> void:
	assert_eq(OsAvatar.tint_of("ClosedMind"), OsAvatar.tint_of("ClosedMind"))


func test_balance_history_rebuilds_end_of_day_balances() -> void:
	var ledger: Ledger = Ledger.new(100000)
	ledger.credit(5000, &"test", "jour 1", 10)
	ledger.debit(2000, &"test", "jour 2", GameClock.TICKS_PER_DAY + 10)
	ledger.credit(1000, &"test", "jour 3", GameClock.TICKS_PER_DAY * 2 + 10)
	var history: PackedFloat32Array = FinancePage.balance_history(ledger, 30)
	assert_eq(history.size(), 3, "Pas de jours avant le premier jour de la partie.")
	assert_almost_eq(history[0], 1050.0, 0.01)
	assert_almost_eq(history[1], 1030.0, 0.01)
	assert_almost_eq(history[2], 1040.0, 0.01)


func test_meter_turns_red_past_the_danger_line() -> void:
	var meter: OsMeter = OsMeter.create("VRAM", "9 / 8 Go", 1.1, OsStyle.SUCCESS, 0.8, 1.0)
	add_child_autofree(meter)
	var bar: MeterBar = meter.get_child(1) as MeterBar
	assert_eq(bar.color, OsStyle.DANGER)
	assert_eq(bar.ratio, 1.0)
