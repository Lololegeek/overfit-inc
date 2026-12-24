extends GutTest
## Carte de l'entreprise du HUD : défi de la semaine et mode d'emploi des premiers objectifs.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_the_weekly_challenge_shows_under_the_goal() -> void:
	var company: Company = Company.create(_data, 6)
	var card: HudCompanyCard = HudCompanyCard.new()
	add_child_autofree(card)
	card.show_company(company)
	assert_eq(card.challenge_text(), "", "Pas de défi le premier jour.")
	company.stats.contracts_signed = 40
	company.challenges.end_day(_data.challenges, company, _data.challenges.first_day - 1, 0, DayReport.new())
	card.show_company(company)
	var def: ChallengeDef = _data.challenges.find(company.challenges.current)
	assert_true(card.challenge_text().contains(def.title))
	company.challenges.done = true
	card.show_company(company)
	assert_true(card.challenge_text().contains("réussi"))
	company.sandbox = true
	card.show_company(company)
	assert_eq(card.challenge_text(), "", "Rien en Sandbox.")


func test_first_goals_say_where_to_go() -> void:
	var company: Company = Company.create(_data, 6)
	var card: HudCompanyCard = HudCompanyCard.new()
	add_child_autofree(card)
	card.show_company(company)
	assert_string_contains(card.goal_how_text(), "GPU Manager", "d'abord lancer un modèle")
	assert_string_contains(card.goal_how_text(), "ClientHub")
	company.goals.completed = _data.goals.size() - 1
	card.show_company(company)
	assert_eq(card.goal_how_text(), "", "plus de mode d'emploi en fin de campagne")
	company.sandbox = true
	card.show_company(company)
	assert_eq(card.goal_how_text(), "")


func test_every_early_goal_has_a_short_how() -> void:
	for i: int in 9:
		var goal: GoalDef = _data.goals.at(i)
		assert_false(goal.how.is_empty(), "%s sans mode d'emploi" % goal.id)
		assert_lte(goal.how.length(), 70, "%s : ligne trop longue pour le HUD" % goal.id)
