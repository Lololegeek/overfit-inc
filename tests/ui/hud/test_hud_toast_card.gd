extends GutTest
## Notifications du HUD : le bon médaillon selon le message, et le titre court.


func test_daily_report_is_a_bank_message_even_with_a_failed_sla() -> void:
	assert_eq(HudToastCard.kind_of("Bilan du jour 12 : +4 120 € · 18 SLA tenus, 1 raté")[1], &"bank")


func test_outage_is_a_red_warning() -> void:
	var kind: Array = HudToastCard.kind_of("Panne chez Alibubba Cloud : 3 contrats ratés")
	assert_eq(kind[2], "!")


func test_short_prefix_becomes_the_title() -> void:
	assert_eq(HudToastCard.split("Objectif atteint : Signer un premier client"),
			PackedStringArray(["Objectif atteint", "Signer un premier client"]))
	assert_eq(HudToastCard.split("Vous avez dormi 8 h 00.")[0], "")


func test_card_shows_the_message() -> void:
	var card: HudToastCard = autofree(HudToastCard.build("Trophée débloqué : Premier robot"))
	assert_eq((card.find_child("Text", true, false) as Label).text, "Premier robot")


func test_pc_notifier_shows_the_title_once() -> void:
	var notifier: OsNotifier = OsNotifier.new()
	add_child_autofree(notifier)
	notifier.notify("Bilan du jour 12 : +4 120,50 € · 18 SLA tenus")
	assert_eq(notifier.text(), "Bilan du jour 12 : +4 120,50 € · 18 SLA tenus", "Le message complet reste lisible par le code.")
	assert_eq((notifier.find_child("Text", true, false) as Label).text, "+4 120,50 € · 18 SLA tenus", "Le titre n'est pas répété.")
