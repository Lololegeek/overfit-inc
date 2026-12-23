extends GutTest
## Réseau Pioupiou : données valides, posts chaque soir, réactions à la
## journée du joueur, limite de posts gardés, sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 33)
	_company.goals.enabled = false
	_company.feed.posts.clear()


func test_feed_data_is_valid() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	assert_gte(_data.feed.filler.size(), 20)
	for trigger: StringName in FeedSettings.TRIGGERS:
		assert_false(_data.feed.reaction_lines(trigger).is_empty(), "Pas de réaction pour %s" % trigger)


func test_a_new_game_starts_with_welcome_posts() -> void:
	var fresh: Company = Company.create(_data, 7)
	assert_eq(fresh.feed.posts.size(), 4)
	var about: int = 0
	for post: FeedPost in fresh.feed.posts:
		assert_eq(post.day, 0)
		assert_false(post.text.contains("{company}"))
		if post.about_you:
			about += 1
	assert_eq(about, 2, "Deux réactions à l'ouverture de l'entreprise.")


func test_each_evening_adds_posts() -> void:
	_company.end_day(0, 0)
	assert_gte(_company.feed.posts.size(), _data.feed.posts_per_day_min)
	assert_lte(_company.feed.posts.size(), _data.feed.posts_per_day_max + FeedSettings.TRIGGERS.size())
	for post: FeedPost in _company.feed.posts:
		assert_false(post.text.contains("{company}"))
		assert_not_null(_data.feed.find_account(post.account_id))


func test_an_outage_gets_a_reaction_about_you() -> void:
	var report: DayReport = DayReport.new()
	report.outages = 2
	_company.feed.end_day(_data.feed, _company, report, 3)
	var about: Array[FeedPost] = []
	for post: FeedPost in _company.feed.posts:
		if post.about_you:
			about.append(post)
	assert_eq(about.size(), 1)
	assert_true(about[0].text.contains(Feed.COMPANY_NAME))
	assert_eq(about[0].day, 3)


func test_a_new_megaproject_is_commented_once() -> void:
	_company.megaprojects.owned.append(&"garden_reactor")
	var report: DayReport = DayReport.new()
	_company.feed.end_day(_data.feed, _company, report, 0)
	_company.feed.end_day(_data.feed, _company, report, 1)
	var about: int = 0
	for post: FeedPost in _company.feed.posts:
		if post.about_you:
			about += 1
	assert_eq(about, 1)


func test_the_season_ranking_gets_a_reaction() -> void:
	var report: DayReport = DayReport.new()
	report.season_rank = 2
	_company.feed.end_day(_data.feed, _company, report, 30)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"podium")), "Un podium fait réagir.")
	_company.feed.posts.clear()
	report.season_rank = 7
	_company.feed.end_day(_data.feed, _company, report, 60)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"season_flop")), "Une saison ratée aussi.")


func test_a_rival_release_is_announced_on_the_feed() -> void:
	var report: DayReport = DayReport.new()
	report.releases = 1
	_company.feed.end_day(_data.feed, _company, report, 5)
	var texts: Array[String] = []
	for line: FeedLine in _data.feed.reaction_lines(&"rival_release"):
		texts.append(line.text)
	var found: bool = false
	for post: FeedPost in _company.feed.posts:
		if texts.has(post.text):
			found = true
			assert_false(post.about_you, "Une sortie de concurrent ne parle pas de vous.")
	assert_true(found, "La sortie est annoncée.")


func _has_reaction_from(lines: Array[FeedLine]) -> bool:
	for post: FeedPost in _company.feed.posts:
		if not post.about_you:
			continue
		for line: FeedLine in lines:
			if post.text == line.text.replace("{company}", Feed.COMPANY_NAME):
				return true
	return false


func test_only_the_latest_posts_are_kept() -> void:
	for day: int in 40:
		_company.feed.end_day(_data.feed, _company, DayReport.new(), day)
	assert_eq(_company.feed.posts.size(), _data.feed.max_kept)
	assert_eq(_company.feed.posts[0].day, 39, "Le plus récent en premier.")


func test_feed_survives_a_save() -> void:
	_company.end_day(0, 0)
	var copy: Company = CompanyCodec.decode(JSON.parse_string(JSON.stringify(CompanyCodec.encode(_company))), _data)
	assert_eq(copy.feed.posts.size(), _company.feed.posts.size())
	assert_eq(copy.feed.posts[0].text, _company.feed.posts[0].text)
	assert_eq(copy.feed.posts[0].likes, _company.feed.posts[0].likes)


func test_the_player_posts_once_a_day_and_gains_hype() -> void:
	var post: FeedPlayerPost = _data.feed.find_player_post(&"meme")
	var chance: float = post.backfire_chance
	post.backfire_chance = 0.0
	var hype: float = _company.funding.hype
	assert_eq(_company.post_on_feed(&"meme", 4), "")
	post.backfire_chance = chance
	assert_almost_eq(_company.funding.hype, hype + post.hype, 0.01)
	assert_eq(_company.feed.posts[0].account_id, FeedSettings.PLAYER_ACCOUNT)
	assert_true(_company.feed.posts[0].about_you)
	assert_ne(_company.post_on_feed(&"big_claim", 4), "", "Un seul post par jour.")
	assert_eq(_company.post_on_feed(&"meme", 5), "", "Le lendemain, c'est reparti.")


func test_open_weights_bring_reputation() -> void:
	var post: FeedPlayerPost = _data.feed.find_player_post(&"open_weights")
	var chance: float = post.backfire_chance
	post.backfire_chance = 0.0
	var reputation: float = _company.reputation.value()
	assert_eq(_company.post_on_feed(&"open_weights", 6), "")
	post.backfire_chance = chance
	assert_gt(_company.reputation.value(), reputation, "Publier des poids, ça plaît.")
	for id: StringName in [&"agent_launch", &"bench_chart"]:
		assert_not_null(_data.feed.find_player_post(id), String(id))


func test_a_backfire_answers_the_post_and_costs_reputation() -> void:
	var post: FeedPlayerPost = _data.feed.find_player_post(&"jab")
	var chance: float = post.backfire_chance
	post.backfire_chance = 1.0
	var reputation: float = _company.reputation.value()
	assert_eq(_company.post_on_feed(&"jab", 2), "")
	post.backfire_chance = chance
	assert_eq(_company.feed.posts.size(), 2)
	assert_eq(_company.feed.posts[0].account_id, &"closedmind", "La réponse arrive au-dessus du post.")
	assert_true(_company.feed.posts[0].text.contains(Feed.COMPANY_NAME))
	assert_almost_eq(_company.reputation.value(), reputation + post.reputation + post.backfire_reputation, 0.01)
	var outcome: String = PioupiouPage.publish_outcome(_company.feed, _data.feed, 0)
	assert_true(outcome.begins_with("Bad buzz"), "Le bad buzz est annoncé.")
	assert_true(outcome.contains(_data.feed.find_account(&"closedmind").name))
	assert_eq(PioupiouPage.publish_outcome(_company.feed, _data.feed, 1), "Publié. Croisez les doigts.")


func test_apologies_need_an_outage_the_day_before() -> void:
	assert_ne(_company.post_on_feed(&"apology", 3), "")
	var report: DayReport = DayReport.new()
	report.outages = 1
	_company.feed.end_day(_data.feed, _company, report, 2)
	assert_eq(_company.post_on_feed(&"apology", 3), "")


func test_player_post_days_are_saved() -> void:
	_company.post_on_feed(&"meme", 6)
	var copy: Feed = Feed.create(1)
	copy.load_dict(_company.feed.to_dict())
	assert_eq(copy.last_player_day, 6)
	assert_ne(copy.post_blocker(_data.feed.find_player_post(&"meme"), 6), "")


func test_three_bad_buzz_unlock_a_trophy() -> void:
	var post: FeedPlayerPost = _data.feed.find_player_post(&"big_claim")
	var chance: float = post.backfire_chance
	post.backfire_chance = 1.0
	for day: int in 3:
		_company.post_on_feed(&"big_claim", day)
	post.backfire_chance = chance
	assert_eq(_company.feed.published, 3)
	assert_eq(_company.feed.backfires, 3)
	_company.check_achievements(3)
	assert_true(_company.achievements.is_unlocked(&"bad_buzz"))
	assert_false(_company.achievements.is_unlocked(&"influencer"))


func test_no_apologies_on_the_first_day() -> void:
	assert_ne(_company.post_on_feed(&"apology", 0), "")


func test_parties_and_resignations_get_a_reaction() -> void:
	_company.staff.add_special("Sam Dropout", &"intern", &"suspiciously_normal", 1000, 0)
	_company.staff.add_special("Max Pool", &"intern", &"suspiciously_normal", 1000, 0)
	assert_eq(_company.throw_party(3, 0), "")
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 3)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"party")), "Une fête d'équipe, ça se voit sur Pioupiou.")
	_company.feed.posts.clear()
	var report: DayReport = DayReport.new()
	report.staff_quits = 1
	_company.feed.end_day(_data.feed, _company, report, 4)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"team_quit")))
	assert_false(_has_reaction_from(_data.feed.reaction_lines(&"party")), "La fête d'hier n'est plus une nouvelle.")


func test_jean_michel_posts_when_a_saga_mail_arrives() -> void:
	assert_not_null(_data.feed.find_account(&"jean_michel"))
	_company.saga.last_day = 6
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 6)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"saga")), "Jean-Michel annonce son mail sur Pioupiou.")
	_company.feed.posts.clear()
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 7)
	assert_false(_has_reaction_from(_data.feed.reaction_lines(&"saga")))


func test_a_buyout_offer_starts_rumours_on_pioupiou() -> void:
	_company.acquisitions.last_offer_day = 9
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 9)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"buyout")), "Une offre de rachat, ça fuite toujours.")
	_company.feed.posts.clear()
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 10)
	assert_false(_has_reaction_from(_data.feed.reaction_lines(&"buyout")))


func test_a_refused_buyout_is_celebrated_on_pioupiou() -> void:
	_company.acquisitions.last_refuse_day = 14
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 14)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"buyout_refused")), "Dire non à un géant, ça se commente.")
	_company.feed.posts.clear()
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 15)
	assert_false(_has_reaction_from(_data.feed.reaction_lines(&"buyout_refused")))


func test_a_won_challenge_gets_a_cheer_on_pioupiou() -> void:
	_company.challenges.last_win_day = 12
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 12)
	assert_true(_has_reaction_from(_data.feed.reaction_lines(&"challenge")), "Un défi réussi, ça se fête sur Pioupiou.")


func test_agents_and_the_bakery_post_on_pioupiou() -> void:
	var authors: Array[StringName] = []
	for post: FeedLine in _data.feed.filler:
		authors.append(post.account_id)
	assert_true(authors.has(&"agent7"), "L'agent autonome poste.")
	assert_true(authors.has(&"boulangerie"), "La boulangerie poste.")


func test_the_feed_talks_about_the_season_eight_news() -> void:
	assert_gte(_data.feed.filler.size(), 50)
	var texts: String = ""
	for post: FeedLine in _data.feed.filler:
		texts += post.text + "\n"
	assert_string_contains(texts, "RouBench")
	assert_string_contains(texts, "syndicat")


func _posts_about_you() -> Array[String]:
	var texts: Array[String] = []
	for post: FeedPost in _company.feed.posts:
		if post.about_you:
			texts.append(post.text)
	return texts


func test_a_first_robot_line_and_agent_are_commented() -> void:
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 0)
	_company.feed.posts.clear()
	_company.robots._next_id = 2
	_company.agents._next_id = 2
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 1)
	var texts: Array[String] = _posts_about_you()
	assert_true(texts.size() >= 2, "Une réaction pour le robot et une pour l'agent.")
	assert_true(texts.any(func(text: String) -> bool: return text.contains("robot")))
	assert_true(texts.any(func(text: String) -> bool: return text.contains("agent")))


func test_an_old_save_does_not_reannounce_its_robots() -> void:
	_company.robots._next_id = 3
	_company.agents._next_id = 2
	var raw: Dictionary = _company.feed.to_dict()
	raw.erase("robots_seen")
	raw.erase("agents_seen")
	_company.feed.load_dict(raw)
	_company.feed.posts.clear()
	_company.feed.end_day(_data.feed, _company, DayReport.new(), 5)
	var launches: Array[String] = _posts_about_you().filter(func(text: String) -> bool:
		return text.contains("robot") or text.contains("agent IA"))
	assert_eq(launches.size(), 0, "Rien de neuf : pas d'annonce.")
