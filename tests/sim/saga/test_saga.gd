extends GutTest
## Saga Alibubba : chapitres dans l'ordre, réponses et leurs effets,
## chapitres conditionnels, embauche de Jean-Michel et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 5)
	_company.goals.enabled = false


## Fait avancer la saga jusqu'au prochain mail (ou null si elle est finie).
func _next_mail(from_day: int = 0) -> MailMessage:
	for day: int in range(from_day, from_day + 60):
		var mail: MailMessage = _company.saga.tick(_data.saga, day)
		if mail != null:
			_company.mailbox.add(mail)
			return mail
	return null


func _answer(mail: MailMessage, choice_id: StringName) -> String:
	return _company.answer_mail(mail.id, choice_id, _company.saga.last_day, 0)


func test_data_loads_the_saga() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.saga.chapters.size(), 10)
	assert_not_null(_data.providers.find(_data.saga.provider_id), "La saga parle d'un vrai hébergeur du jeu.")
	assert_not_null(_data.staff.find_role(_data.saga.hire_role))
	assert_not_null(_data.staff.find_quirk(_data.saga.hire_quirk))
	for chapter: SagaChapter in _data.saga.chapters:
		assert_false(chapter.choices.is_empty(), "%s propose des réponses." % chapter.id)


func test_first_chapter_waits_its_day_and_comes_once() -> void:
	var first: SagaChapter = _data.saga.chapters[0]
	assert_null(_company.saga.tick(_data.saga, first.min_day - 1))
	var mail: MailMessage = _company.saga.tick(_data.saga, first.min_day)
	assert_not_null(mail)
	assert_eq(mail.saga_chapter, first.id)
	assert_true(mail.awaits_answer())
	assert_null(_company.saga.tick(_data.saga, first.min_day), "Un chapitre par jour au plus.")


func test_chapters_arrive_through_end_day() -> void:
	for day: int in 10:
		_company.end_day(day, day)
	var saga_mails: Array[MailMessage] = _company.mailbox.messages().filter(
			func(mail: MailMessage) -> bool: return not mail.saga_chapter.is_empty())
	assert_gte(saga_mails.size(), 1)


func test_answering_applies_cash_and_closes_the_mail() -> void:
	_next_mail()
	var goodwill: MailMessage = _next_mail(_company.saga.last_day)
	assert_eq(goodwill.saga_chapter, &"goodwill")
	var before: int = _company.ledger.balance_cents()
	assert_eq(_answer(goodwill, &"cents"), "")
	assert_eq(_company.ledger.balance_cents(), before + 37)
	assert_false(goodwill.awaits_answer())
	assert_true(goodwill.answer.contains("0,37"))
	assert_ne(_answer(goodwill, &"mug"), "", "On ne répond qu'une fois.")


func test_ultra_plus_halves_alibubba_outages_then_the_truth_comes_out() -> void:
	_next_mail()
	_next_mail(_company.saga.last_day)
	var upgrade: MailMessage = _next_mail(_company.saga.last_day)
	assert_eq(upgrade.saga_chapter, &"ultra_plus")
	var day: int = _company.saga.last_day
	assert_eq(_answer(upgrade, &"buy"), "")
	assert_almost_eq(_company.outage_multipliers(day)[_data.saga.provider_id], 0.5, 0.0001)
	assert_almost_eq(_company.outage_multipliers(day + 30)[_data.saga.provider_id], 1.0, 0.0001)
	var seen: Array[StringName] = []
	var mail: MailMessage = _next_mail(_company.saga.last_day)
	while mail != null:
		seen.append(mail.saga_chapter)
		mail = _next_mail(_company.saga.last_day)
	assert_true(seen.has(&"repainted"), "La vérité sur les serveurs repeints finit par sortir.")
	assert_false(seen.has(&"ipo_payout"), "Pas de dividendes sans avoir investi.")


func test_without_the_upgrade_the_revelation_is_skipped() -> void:
	var seen: Array[StringName] = []
	var mail: MailMessage = _next_mail()
	while mail != null:
		seen.append(mail.saga_chapter)
		if mail.saga_chapter == &"ipo":
			_company.ledger.credit(100_000_00, &"test", "Héritage", 0)
			assert_eq(_answer(mail, &"invest"), "")
		mail = _next_mail(_company.saga.last_day)
	assert_false(seen.has(&"repainted"))
	assert_true(seen.has(&"ipo_payout"))
	assert_true(_company.saga.is_over(_data.saga))


func test_a_choice_you_cannot_afford_is_refused() -> void:
	_next_mail()
	_next_mail(_company.saga.last_day)
	var upgrade: MailMessage = _next_mail(_company.saga.last_day)
	_company.ledger.debit(_company.ledger.balance_cents(), &"test", "Tout dépensé", 0)
	assert_ne(_answer(upgrade, &"buy"), "")
	assert_true(upgrade.awaits_answer())


func test_jean_michel_can_join_the_team() -> void:
	var mail: MailMessage = _next_mail()
	while mail != null and mail.saga_chapter != &"resignation":
		mail = _next_mail(_company.saga.last_day)
	assert_not_null(mail)
	assert_eq(_answer(mail, &"hire"), "")
	assert_eq(_company.staff.size(), 1)
	assert_eq(_company.staff.employees[0].quirk_id, _data.saga.hire_quirk)
	assert_lt(_company.outage_multiplier(), 1.0)


func test_saga_and_answers_are_saved() -> void:
	_next_mail()
	var goodwill: MailMessage = _next_mail(_company.saga.last_day)
	_answer(goodwill, &"mug")
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.saga.next_index, _company.saga.next_index)
	assert_eq(restored.saga.last_day, _company.saga.last_day)
	var saved: MailMessage = restored.mailbox.find(goodwill.id)
	assert_eq(saved.saga_chapter, &"goodwill")
	assert_eq(saved.choices.size(), 3)
	assert_eq(saved.answer, goodwill.answer)


## Répond à chaque chapitre par le choix demandé (ou le premier) jusqu'à la fin.
func _play_all(picks: Dictionary, stop_after: StringName = &"") -> Array[StringName]:
	_company.ledger.credit(100_000_00, &"test", "Mécène", 0)
	var seen: Array[StringName] = []
	var day: int = 0
	while true:
		var mail: MailMessage = _next_mail(day)
		if mail == null:
			break
		seen.append(mail.saga_chapter)
		var chapter: SagaChapter = _data.saga.find_chapter(mail.saga_chapter)
		var choice: StringName = picks.get(mail.saga_chapter, chapter.choices[0].id)
		assert_eq(_answer(mail, choice), "", "Réponse %s à %s" % [choice, mail.saga_chapter])
		if mail.saga_chapter == stop_after:
			break
		day = _company.saga.last_day + 1
	return seen


func test_season_two_branches_on_the_hire() -> void:
	var hired: Array[StringName] = _play_all({&"resignation": &"hire"})
	assert_true(hired.has(&"jm_inside"), "Jean-Michel écrit de chez vous.")
	assert_false(hired.has(&"jm_influencer"))
	before_each()
	var free: Array[StringName] = _play_all({&"resignation": &"decline"})
	assert_true(free.has(&"jm_influencer"), "Sans embauche, il devient influenceur.")
	assert_false(free.has(&"jm_inside"))


func test_season_two_buyout_and_mugs() -> void:
	var seen: Array[StringName] = _play_all({&"sea_datacenter": &"cabin", &"audit": &"truth", &"buyout": &"buy"}, &"owner_mugs")
	for id: StringName in [&"reborn", &"storm", &"class_action", &"buyout", &"owner_mugs"]:
		assert_true(seen.has(id), "Chapitre %s reçu." % id)
	assert_true(_company.saga.has_flag(&"owns_alibubba"))
	assert_lt(_company.saga.outage_factor(_company.saga.last_day), 1.0)


func test_old_saves_with_jean_michel_get_the_flag() -> void:
	_company.staff.add_special("Jean-Michel Bonheur", _data.saga.hire_role, _data.saga.hire_quirk, 100, 0)
	_company.saga.sync_hire(_data.saga, _company.staff)
	assert_true(_company.saga.has_flag(Saga.HIRED_FLAG))


func test_season_three_branches_on_the_buyout() -> void:
	var owner: Array[StringName] = _play_all({&"buyout": &"buy"})
	assert_true(owner.has(&"owner_board"), "Le propriétaire d'Alibubba réunit son conseil.")
	assert_false(owner.has(&"pigeon_cloud"))
	assert_true(owner.has(&"season_three_finale"))
	before_each()
	var declined: Array[StringName] = _play_all({&"buyout": &"pass_buyout"})
	assert_true(declined.has(&"pigeon_cloud"), "Sans rachat, le pigeon lance PigeonCloud.")
	assert_false(declined.has(&"owner_board"))
	assert_true(declined.has(&"season_three_finale"))


func test_season_four_branches_on_beta_shares_and_buyout() -> void:
	var owner: Array[StringName] = _play_all({&"buyout": &"buy"})
	for id: StringName in [&"s4_reasoning", &"s4_reasoning_result", &"s4_agi", &"s4_volcano", &"s4_shareholders", &"s4_pigeon_union", &"season_four_finale"]:
		assert_true(owner.has(id), "Chapitre %s reçu." % id)
	assert_false(owner.has(&"s4_pigeon_strike"))
	assert_true(owner.find(&"season_three_finale") < owner.find(&"s4_reasoning"), "La saison 4 suit la saison 3.")
	before_each()
	var other: Array[StringName] = _play_all({&"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass"})
	assert_false(other.has(&"s4_reasoning_result"), "Sans bêta, pas de résultat.")
	assert_false(other.has(&"s4_shareholders"), "Sans actions, pas d'assemblée.")
	assert_true(other.has(&"s4_pigeon_strike"))
	assert_true(other.has(&"season_four_finale"))


func test_received_mails_count_for_the_saga_trophies() -> void:
	var seen: Array[StringName] = _play_all({})
	assert_eq(_company.saga.received, seen.size(), "Les chapitres sautés ne comptent pas.")
	assert_gte(_company.saga.received, 25, "Tous les chemins donnent le trophée des quatre saisons.")
	_company.check_achievements(_company.saga.last_day)
	assert_true(_company.achievements.is_unlocked(&"saga_veteran"))
	assert_gte(_company.saga.received, 33, "Les cinq saisons donnent le trophée des cinq saisons.")
	assert_true(_company.achievements.is_unlocked(&"saga_five_seasons"))
	assert_gte(_company.saga.received, 40, "Les six saisons donnent le trophée des six saisons.")
	assert_true(_company.achievements.is_unlocked(&"saga_six_seasons"))
	assert_gte(_company.saga.received, 48, "Les sept saisons donnent le trophée des sept saisons.")
	assert_true(_company.achievements.is_unlocked(&"saga_seven_seasons"))
	assert_gte(_company.saga.received, 56, "Les huit saisons donnent le trophée des huit saisons.")
	assert_true(_company.achievements.is_unlocked(&"saga_eight_seasons"))
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.saga.received, _company.saga.received)


func test_season_five_branches_on_the_terms_and_the_moon() -> void:
	var blind: Array[StringName] = _play_all({})
	for id: StringName in [&"s5_closedbubba", &"s5_article_47", &"s5_rebrand", &"s5_moon", &"s5_moon_truth", &"s5_pigeon_ceo", &"s5_antitrust", &"season_five_finale"]:
		assert_true(blind.has(id), "Chapitre %s reçu." % id)
	assert_true(blind.has(&"s5_jm_podcast") != blind.has(&"s5_jm_closedbubba"), "Jean-Michel a un seul chapitre, selon l'embauche.")
	assert_true(blind.find(&"season_four_finale") < blind.find(&"s5_closedbubba"), "La saison 5 suit la saison 4.")
	before_each()
	var careful: Array[StringName] = _play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency"})
	assert_false(careful.has(&"s5_article_47"), "Qui lit les conditions échappe à l'article 47.")
	assert_false(careful.has(&"s5_moon_truth"), "Sans investissement, pas de visite à Villeurbanne.")
	assert_true(careful.has(&"season_five_finale"))


func test_the_careful_path_still_reaches_the_five_seasons_trophy() -> void:
	_play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency", &"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass"})
	assert_gte(_company.saga.received, 33, "Même le chemin le plus court passe le seuil.")


func test_season_six_branches_on_the_pigeon_lab_and_the_agents() -> void:
	var curious: Array[StringName] = _play_all({&"s6_jm_agent": &"agent_vs_agent", &"s6_pigeon_ipo": &"buy_roucoule"})
	for id: StringName in [&"s6_roucoule", &"s6_roucoule_logs", &"s6_jm_agent", &"s6_agents_wedding", &"s6_mug_points", &"s6_gpu_shortage", &"s6_pigeon_ipo", &"s6_pigeon_dividend", &"season_six_finale"]:
		assert_true(curious.has(id), "Chapitre %s reçu." % id)
	assert_true(curious.has(&"s6_jm_twin") != curious.has(&"s6_jm_replaced"), "Jean-Michel a un seul chapitre, selon l'embauche.")
	assert_true(curious.find(&"season_five_finale") < curious.find(&"s6_roucoule"), "La saison 6 suit la saison 5.")
	before_each()
	var careful: Array[StringName] = _play_all({&"s6_roucoule": &"harder_bench", &"s6_jm_agent": &"pay_mugs", &"s6_pigeon_ipo": &"write_analysis"})
	assert_false(careful.has(&"s6_roucoule_logs"), "Sans Roucoule-7B, pas de journaux volés.")
	assert_false(careful.has(&"s6_agents_wedding"), "Sans agent contre agent, pas de mariage.")
	assert_false(careful.has(&"s6_pigeon_dividend"), "Sans actions, pas de dividende.")
	assert_true(careful.has(&"season_six_finale"))


func test_the_careful_path_still_reaches_the_six_seasons_trophy() -> void:
	_play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency", &"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass",
			&"s6_roucoule": &"harder_bench", &"s6_jm_agent": &"pay_mugs", &"s6_pigeon_ipo": &"write_analysis"})
	assert_gte(_company.saga.received, 40, "Même le chemin le plus court donne les six saisons.")


func test_season_seven_branches_on_the_rules_and_the_lawsuit() -> void:
	var careful: Array[StringName] = _play_all({})
	for id: StringName in [&"s7_regulation", &"s7_audit", &"s7_distill", &"s7_lawsuit", &"s7_humanoid", &"s7_slop", &"s7_quantum", &"season_seven_finale"]:
		assert_true(careful.has(id), "Chapitre %s reçu." % id)
	assert_false(careful.has(&"s7_fine"), "Un formulaire rempli évite l'amende.")
	assert_true(careful.has(&"s7_jm_raise") != careful.has(&"s7_jm_food_truck"), "Jean-Michel a un seul chapitre, selon l'embauche.")
	assert_true(careful.find(&"season_six_finale") < careful.find(&"s7_regulation"), "La saison 7 suit la saison 6.")
	before_each()
	var lazy: Array[StringName] = _play_all({&"s7_regulation": &"skip_form", &"s7_distill": &"distill_back"})
	assert_true(lazy.has(&"s7_fine"), "Sans formulaire, l'amende tombe.")
	assert_false(lazy.has(&"s7_audit"))
	assert_false(lazy.has(&"s7_lawsuit"), "Sans plainte, pas de procès.")
	assert_true(lazy.has(&"season_seven_finale"))


func test_the_shortest_path_still_reaches_the_seven_seasons_trophy() -> void:
	_play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency", &"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass",
			&"s6_roucoule": &"harder_bench", &"s6_jm_agent": &"pay_mugs", &"s6_pigeon_ipo": &"write_analysis",
			&"s7_regulation": &"skip_form", &"s7_distill": &"distill_back"})
	assert_gte(_company.saga.received, 48, "Même le chemin le plus court donne les sept saisons.")
	_company.check_achievements(_company.saga.last_day)
	assert_true(_company.achievements.is_unlocked(&"saga_seven_seasons"))


func test_season_eight_branches_on_the_launch_and_the_union() -> void:
	var rushed: Array[StringName] = _play_all({})
	for id: StringName in [&"s8_convergence", &"s8_hotfix", &"s8_energy", &"s8_agents_union", &"s8_union_party", &"s8_ads", &"s8_glasses", &"season_eight_finale"]:
		assert_true(rushed.has(id), "Chapitre %s reçu." % id)
	assert_false(rushed.has(&"s8_crown"), "Un modèle lancé trop tôt ne gagne pas le benchmark.")
	assert_true(rushed.has(&"s8_jm_memoir") != rushed.has(&"s8_jm_viral"), "Jean-Michel a un seul chapitre, selon l'embauche.")
	assert_true(rushed.find(&"season_seven_finale") < rushed.find(&"s8_convergence"), "La saison 8 suit la saison 7.")
	before_each()
	var patient: Array[StringName] = _play_all({&"s8_convergence": &"wait_convergence", &"s8_agents_union": &"turn_it_off_and_on"})
	assert_true(patient.has(&"s8_crown"), "Le modèle patient bat Roucou-8.")
	assert_false(patient.has(&"s8_hotfix"))
	assert_false(patient.has(&"s8_union_party"), "Sans accord, pas de fête du syndicat.")
	assert_true(patient.has(&"season_eight_finale"))


func test_the_shortest_path_still_reaches_the_eight_seasons_trophy() -> void:
	_play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency", &"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass",
			&"s6_roucoule": &"harder_bench", &"s6_jm_agent": &"pay_mugs", &"s6_pigeon_ipo": &"write_analysis",
			&"s7_regulation": &"skip_form", &"s7_distill": &"distill_back",
			&"s8_convergence": &"wait_convergence", &"s8_agents_union": &"turn_it_off_and_on"})
	assert_gte(_company.saga.received, 56, "Même le chemin le plus court donne les huit saisons.")
	_company.check_achievements(_company.saga.last_day)
	assert_true(_company.achievements.is_unlocked(&"saga_eight_seasons"))


func test_season_nine_branches_on_the_pigeon_consultant() -> void:
	var hired: Array[StringName] = _play_all({&"s9_consultant": &"hire_pigeon_consultant"})
	assert_true(hired.has(&"s9_audit"), "Le consultant rend son audit.")
	assert_false(hired.has(&"s9_mega_consultant"))
	for id: StringName in [&"s9_roucou_bot", &"s9_breloque", &"s9_copain", &"s9_agent_wedding", &"s9_jm_promotion", &"season_nine_finale"]:
		assert_true(hired.has(id), "Chapitre %s reçu." % id)
	assert_true(hired.find(&"season_eight_finale") < hired.find(&"s9_consultant"), "La saison 9 suit la saison 8.")
	before_each()
	var declined: Array[StringName] = _play_all({&"s9_consultant": &"just_coffee"})
	assert_true(declined.has(&"s9_mega_consultant"), "Sans mission, le pigeon part chez Méga.")
	assert_false(declined.has(&"s9_audit"))


func test_the_shortest_path_still_reaches_the_nine_seasons_trophy() -> void:
	_play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency", &"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass",
			&"s6_roucoule": &"harder_bench", &"s6_jm_agent": &"pay_mugs", &"s6_pigeon_ipo": &"write_analysis",
			&"s7_regulation": &"skip_form", &"s7_distill": &"distill_back",
			&"s8_convergence": &"wait_convergence", &"s8_agents_union": &"turn_it_off_and_on"})
	assert_gte(_company.saga.received, 64, "Même le chemin le plus court donne les neuf saisons.")
	_company.check_achievements(_company.saga.last_day)
	assert_true(_company.achievements.is_unlocked(&"saga_nine_seasons"))


func test_season_ten_branches_on_playing_yourself() -> void:
	var actor: Array[StringName] = _play_all({&"s10_movie": &"play_yourself"})
	assert_true(actor.has(&"s10_on_set"), "L'acteur a un agent artistique.")
	assert_false(actor.has(&"s10_rights"))
	for id: StringName in [&"s10_casting", &"s10_trailer", &"s10_robots_extras", &"s10_premiere", &"season_ten_finale"]:
		assert_true(actor.has(id), "Chapitre %s reçu." % id)
	assert_true(actor.find(&"season_nine_finale") < actor.find(&"s10_movie"), "La saison 10 suit la saison 9.")
	before_each()
	var landlord: Array[StringName] = _play_all({&"s10_movie": &"rent_garage"})
	assert_true(landlord.has(&"s10_rights"), "Sans rôle, on parle des droits du film.")
	assert_false(landlord.has(&"s10_on_set"))


func test_the_shortest_path_still_reaches_the_ten_seasons_trophy() -> void:
	_play_all({&"s5_closedbubba": &"read_all", &"s5_moon": &"ask_latency", &"buyout": &"pass_buyout", &"s4_reasoning": &"ask_hello", &"s4_ipo": &"pass",
			&"s6_roucoule": &"harder_bench", &"s6_jm_agent": &"pay_mugs", &"s6_pigeon_ipo": &"write_analysis",
			&"s7_regulation": &"skip_form", &"s7_distill": &"distill_back",
			&"s8_convergence": &"wait_convergence", &"s8_agents_union": &"turn_it_off_and_on"})
	assert_gte(_company.saga.received, 71, "Même le chemin le plus court donne les dix saisons.")
	_company.check_achievements(_company.saga.last_day)
	assert_true(_company.achievements.is_unlocked(&"saga_ten_seasons"))
