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
