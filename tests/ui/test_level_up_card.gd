extends GutTest
## Écran « Niveau supérieur ! », annonce des niveaux et refus du monde.

var _data: GameData


func before_all() -> void:
	_data = GameData.load_all()


func test_the_card_lists_what_each_level_brings() -> void:
	var card: LevelUpCard = LevelUpCard.new()
	add_child_autofree(card)
	card.show_level(_data.levels, 2, 3)
	assert_true(card.visible)
	assert_eq(card.title_text(), _data.levels.at(3).title)
	var expected: Array[StringName] = _data.levels.at(2).unlocks + _data.levels.at(3).unlocks
	assert_eq(card.features_shown(), expected)
	card.close()
	assert_false(card.visible)


func test_the_card_names_the_next_unlock() -> void:
	assert_string_contains(LevelUpCard.next_text(_data.levels, 1), "niveau 2")
	assert_eq(LevelUpCard.next_text(_data.levels, _data.levels.size()), "Tout est débloqué.")


func test_watcher_announces_levels_only_during_play() -> void:
	var company: Company = Company.create(_data, 3)
	var watcher: LevelWatcher = LevelWatcher.new()
	assert_eq(watcher.poll(company).size(), 0)
	company.goals.completed = 1
	assert_eq(watcher.poll(company), [2] as Array[int])
	assert_eq(watcher.poll(company).size(), 0)
	var other: Company = Company.create(_data, 4)
	other.goals.completed = 9
	assert_eq(watcher.poll(other).size(), 0, "une partie chargée repart sans annonce")


func test_the_street_door_says_how_to_open_it() -> void:
	var company: Company = Company.create(_data, 3)
	var refusal: String = LevelGate.refusal(&"enter_street", company)
	assert_string_contains(refusal, "niveau 2")
	assert_string_contains(refusal, _data.goals.at(0).title)
	assert_eq(LevelGate.refusal(&"use_computer", company), "")
	company.goals.completed = 1
	assert_eq(LevelGate.refusal(&"enter_street", company), "")


func test_the_hud_shows_the_level_and_its_bar() -> void:
	var company: Company = Company.create(_data, 3)
	var card: HudCompanyCard = HudCompanyCard.new()
	add_child_autofree(card)
	card.show_company(company)
	assert_string_contains(card.level_text(), "Niveau 1")
	assert_string_contains(card.level_text(), "XP")
