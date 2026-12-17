extends GutTest
## Titres et bilan de fin de partie : chargement, ordre de priorité, titre par
## défaut et chiffres affichés.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 77)
	_company.goals.enabled = false


func test_data_loads_titles_and_a_fallback() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.careers.titles.size(), 8)
	assert_ne(_data.careers.fallback.title, "")
	assert_true(_data.careers.fallback.conditions.is_empty(), "Le titre par défaut va à tout le monde.")


func test_a_quiet_game_gets_the_fallback_title() -> void:
	assert_eq(_data.careers.title_for(_company), _data.careers.fallback)


func test_the_first_matching_title_wins() -> void:
	_company.stats.trained_models = 20
	assert_eq(_data.careers.title_for(_company).id, &"lab_genius")
	_company.funding.is_public = true
	_company.stats.parties_thrown = 5
	assert_eq(_data.careers.title_for(_company).id, &"ipo_party", "Le titre le plus rare passe devant.")


func test_summary_lists_the_numbers_of_the_game() -> void:
	_company.stats.contracts_completed = 42
	var summary: CareerSummary = CareerSummary.of(_company)
	assert_not_null(summary.title)
	assert_eq(summary.facts.size(), 8)
	var captions: Array[String] = []
	for fact: Dictionary in summary.facts:
		captions.append(str(fact.get("caption")))
	assert_true(captions.has("trophées"))
	assert_eq(str(summary.facts[2].get("value")), "42")
	assert_eq(str(summary.facts[7].get("value")), "jamais classé")


func test_new_titles_reward_refusals_challenges_and_the_saga() -> void:
	var company: Company = Company.create(_data, 3)
	company.acquisitions.refused = 3
	assert_eq(_data.careers.title_for(company).id, &"unbuyable")
	company = Company.create(_data, 3)
	company.challenges.completed = 12
	assert_eq(_data.careers.title_for(company).id, &"challenge_king")
