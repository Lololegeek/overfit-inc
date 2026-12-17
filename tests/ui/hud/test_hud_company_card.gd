extends GutTest
## Carte de l'entreprise du HUD : la ligne du défi de la semaine.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_the_weekly_challenge_shows_under_the_goal() -> void:
	var company: Company = Company.create(_data, 6)
	var card: HudCompanyCard = HudCompanyCard.new()
	add_child_autofree(card)
	card.show_company(company)
	assert_eq(card.challenge_text(), "", "Pas de défi le premier jour.")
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
