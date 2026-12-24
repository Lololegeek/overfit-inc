extends GutTest
## Applis du PC qui arrivent avec la progression (`AppUnlocks`, `AppUnlockWatcher`).

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_a_new_game_shows_only_the_first_steps() -> void:
	var company: Company = Company.create(_data, 3)
	var shown: Array[StringName] = AppUnlocks.unlocked(company)
	for app_id: StringName in [OsApps.MAIL, OsApps.GOALS, OsApps.CLIENT_HUB, OsApps.GPU_MANAGER, OsApps.BANK, OsApps.SAVES]:
		assert_has(shown, app_id)
	for app_id: StringName in [OsApps.ROBOFAB, OsApps.PITCHR, OsApps.FOLIES, OsApps.LAB, OsApps.CLOUD_SHOP]:
		assert_does_not_have(shown, app_id)
	assert_eq(shown.size(), 6, "six applis au premier jour : %s" % [shown])


func test_goals_and_tiers_bring_the_rest() -> void:
	var company: Company = Company.create(_data, 3)
	company.goals.completed = 1
	assert_true(AppUnlocks.is_unlocked(OsApps.CLOUD_SHOP, company), "après le premier client")
	assert_false(AppUnlocks.is_unlocked(OsApps.LINKEDOUT, company))
	company.tier.index = 1
	for app_id: StringName in [OsApps.LAB, OsApps.MATOS, OsApps.AGENTOPS, OsApps.PERSONA, OsApps.LINKEDOUT]:
		assert_true(AppUnlocks.is_unlocked(app_id, company), "%s au palier Startup" % app_id)
	assert_false(AppUnlocks.is_unlocked(OsApps.ROBOFAB, company))
	company.tier.index = 3
	assert_eq(AppUnlocks.unlocked(company).size(), OsApps.all().size())


func test_sandbox_shows_everything() -> void:
	var company: Company = Company.create(_data, 3)
	company.sandbox = true
	assert_eq(AppUnlocks.unlocked(company).size(), OsApps.all().size())


func test_an_activity_already_in_use_keeps_its_app() -> void:
	var company: Company = Company.create(_data, 3)
	company.robots.lines.append(RobotLine.new())
	assert_true(AppUnlocks.is_unlocked(OsApps.ROBOFAB, company), "une vieille sauvegarde garde RoboFab")


func test_locked_apps_say_how_they_arrive() -> void:
	var company: Company = Company.create(_data, 3)
	assert_string_contains(AppUnlocks.hint(OsApps.LAB, company), "Startup")
	assert_eq(AppUnlocks.hint(OsApps.MAIL, company), "")


func test_watcher_announces_only_what_arrives_during_play() -> void:
	var company: Company = Company.create(_data, 3)
	var watcher: AppUnlockWatcher = AppUnlockWatcher.new()
	assert_eq(watcher.poll(company).size(), 0, "rien d'annoncé au départ")
	company.goals.completed = 1
	var fresh: Array[StringName] = watcher.poll(company)
	assert_has(fresh, OsApps.CLOUD_SHOP)
	assert_has(fresh, OsApps.PIOUPIOU)
	assert_eq(watcher.poll(company).size(), 0, "annoncé une seule fois")
	var loaded: Company = Company.create(_data, 4)
	loaded.tier.index = 2
	assert_eq(watcher.poll(loaded).size(), 0, "une autre partie repart sans annonce")


func test_arrival_toast_wears_the_app_icon() -> void:
	var line: String = AppArrivals.line_for(OsApps.find(OsApps.LAB))
	assert_eq(HudToastCard.kind_of(line)[1], OsApps.LAB)
	assert_eq(HudToastCard.split(line)[0], "Nouvelle appli sur le PC")
