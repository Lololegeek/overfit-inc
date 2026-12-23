extends GutTest
## Carte du défi de la semaine (appli Objectifs) : médaillon selon le sujet,
## frise de la semaine, progression et attente entre deux défis.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func _company_with(id: StringName) -> Company:
	var company: Company = Company.create(_data, 8)
	var challenges: WeeklyChallenges = company.challenges
	challenges.current = id
	challenges.start_day = 10
	challenges.start_value = _data.challenges.find(id).condition.measure(company)
	challenges.target = _data.challenges.find(id).target(1.0)
	return company


func test_robot_challenge_card_has_a_robofab_badge_and_a_week() -> void:
	var card: PanelContainer = autofree(ChallengeCard.build(_company_with(&"robot_rush"), _data.challenges, 12))
	var badge: OsGlyphBadge = card.find_children("*", "OsGlyphBadge", true, false)[0] as OsGlyphBadge
	assert_eq(badge.glyph, &"robofab")
	var week: WeekStrip = card.find_child("ChallengeWeek", true, false) as WeekStrip
	assert_eq(week.elapsed, 2, "Troisième jour du défi.")
	assert_eq((card.find_child("ChallengeProgress", true, false) as Label).text, "0 / 5")


func test_waiting_card_between_two_challenges() -> void:
	var company: Company = Company.create(_data, 8)
	var card: PanelContainer = autofree(ChallengeCard.build(company, _data.challenges, 1))
	assert_null(card.find_child("ChallengeProgress", true, false))


func test_every_challenge_has_its_own_badge() -> void:
	for def: ChallengeDef in _data.challenges.list:
		assert_true(ChallengeCard.GLYPHS.has(def.condition.type), "Médaillon pour %s" % def.id)
