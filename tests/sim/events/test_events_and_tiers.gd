extends GutTest
## Événements aléatoires et paliers de l'entreprise.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 555)


func _trigger(event_id: StringName, day: int = 20) -> DayReport:
	var report: DayReport = DayReport.new()
	_company.events.trigger(_data.events.find(event_id), _company, day, day * 1440, report)
	return report


func test_catalogs_load() -> void:
	assert_true(_data.is_valid(), "\n".join(_data.errors()))
	assert_gt(_data.events.size(), 4)
	assert_eq(_data.tiers.size(), 5)
	assert_eq(_data.tiers.at(0).min_cash_cents, 0)


func test_events_fire_with_the_seed_and_are_reproducible() -> void:
	var first: Array[StringName] = _event_story(8)
	var second: Array[StringName] = _event_story(8)
	assert_false(first.is_empty(), "En 200 jours, il se passe forcément quelque chose.")
	assert_eq(first, second)


func _event_story(seed_value: int) -> Array[StringName]:
	var company: Company = Company.create(_data, seed_value)
	company.ledger.credit(10_000_000, &"test", "Mécène", 0)
	var fired: Array[StringName] = []
	for day: int in 200:
		fired.append_array(company.end_day(day, (day + 1) * 1440).events)
	return fired


func test_no_event_before_its_min_day() -> void:
	var report: DayReport = DayReport.new()
	for day: int in 3:
		assert_null(_company.events.roll(_company, day, day * 1440, report))


func test_power_cut_takes_the_garage_down_that_day() -> void:
	_trigger(&"power_cut", 20)
	var home: Deployment = _company.find_deployment(Company.HOME_DEPLOYMENT)
	_company.events.apply_outages(_company.deployments(), 20)
	assert_true(home.is_down())
	home.down_reason = ""
	_company.events.apply_outages(_company.deployments(), 21)
	assert_false(home.is_down(), "La panne ne dure qu'un jour.")


func test_provider_bankruptcy_shuts_its_servers_only() -> void:
	_company.ledger.credit(1_000_000, &"test", "Mécène", 0)
	_company.rent_server(&"alibubba_discovery", 20, 0)
	_company.rent_server(&"nimbus_7900", 20, 0)
	_trigger(&"provider_bankrupt", 20)
	_company.events.apply_outages(_company.deployments(), 21)
	for machine: Deployment in _company.rentals():
		assert_eq(machine.is_down(), machine.rental.provider_id == &"alibubba_cloud", machine.name)


func test_gpu_shortage_raises_new_rentals_from_the_next_day() -> void:
	var offer: ServerOffer = _data.providers.find(&"nimbus").find_offer(&"nimbus_4090")
	_trigger(&"gpu_shortage", 20)
	assert_eq(_company.rent_price_cents(offer, 20), offer.price_per_day_cents)
	assert_gt(_company.rent_price_cents(offer, 21), offer.price_per_day_cents)
	assert_eq(_company.rent_price_cents(offer, 40), offer.price_per_day_cents)


func test_bench_contamination_lowers_the_cheater() -> void:
	var cheater: NpcModel = _company.market.find_rival(&"bench_maxxers").latest()
	var before: float = cheater.score(&"mmlol")
	_trigger(&"bench_contamination")
	assert_lt(cheater.score(&"mmlol"), before)


func test_cash_and_reputation_events() -> void:
	var balance: int = _company.ledger.balance_cents()
	_trigger(&"tax_audit")
	assert_eq(_company.ledger.balance_cents(), balance - 25_000)
	var reputation: float = _company.reputation.value()
	_trigger(&"viral_post")
	assert_gt(_company.reputation.value(), reputation)


func test_cash_events_grow_with_the_tier() -> void:
	_company.tier.index = 3
	var balance: int = _company.ledger.balance_cents()
	var report: DayReport = _trigger(&"tax_audit")
	var expected: int = roundi(25_000 * _data.events.cash_scale(3))
	assert_gt(expected, 25_000, "Une licorne paie une plus grosse amende.")
	assert_eq(_company.ledger.balance_cents(), balance - expected)
	assert_true(report.lines[0].contains(Money.format(expected)), "Le montant est dans la phrase.")
	assert_false(report.lines[0].contains(EventCatalog.AMOUNT_TAG))


func test_events_make_the_news() -> void:
	var report: DayReport = _trigger(&"weights_leak")
	assert_eq(report.events, [&"weights_leak"] as Array[StringName])
	assert_false(_company.market.news.is_empty())
	assert_almost_eq(_company.events.multiplier(&"offers_multiplier", 21), 1.8, 0.001)


func test_tiers_unlock_with_cash_only_and_never_go_back() -> void:
	assert_eq(_company.tier.index, 0)
	assert_ne(_company.rent_server(&"nimbus_pro6000", 0, 0), "", "Réservé au palier Startup.")
	_company.ledger.credit(_data.tiers.at(2).min_cash_cents, &"test", "Gros contrat", 0)
	var report: DayReport = DayReport.new()
	assert_eq(_company.tier.check(_company.ledger.balance_cents(), _data.tiers, report), 2)
	assert_eq(report.tier_reached, 2)
	assert_eq(_company.rent_server(&"nimbus_pro6000", 0, 0), "")
	_company.ledger.debit(_company.ledger.balance_cents(), &"test", "Tout perdu", 0)
	_company.tier.check(0, _data.tiers, DayReport.new())
	assert_eq(_company.tier.index, 2, "Un palier atteint reste acquis.")


func test_reputation_alone_does_not_unlock_a_tier() -> void:
	_company.reputation.change(90.0)
	_company.end_day(0, 1440)
	assert_eq(_company.tier.index, 0)


func test_heatwave_doubles_the_garage_power_bill_from_the_next_day() -> void:
	var calm: Company = Company.create(_data, 555)
	for company: Company in [_company, calm] as Array[Company]:
		company.events.enabled = false
		company.goals.enabled = false
	_trigger(&"heatwave", 20)
	var home: Deployment = calm.find_deployment(Company.HOME_DEPLOYMENT)
	var bill: int = home.electricity_cents_per_day(calm.settings.electricity_eur_per_kwh)
	assert_gt(bill, 0)
	var hot_before: int = _company.ledger.balance_cents()
	var calm_before: int = calm.ledger.balance_cents()
	_company.end_day(21, 22 * 1440)
	calm.end_day(21, 22 * 1440)
	var hot_spent: int = hot_before - _company.ledger.balance_cents()
	var calm_spent: int = calm_before - calm.ledger.balance_cents()
	assert_eq(hot_spent - calm_spent, bill, "La canicule double la facture d'électricité.")


func test_hype_and_price_war_change_what_clients_pay() -> void:
	_trigger(&"ai_hype", 20)
	assert_almost_eq(_company.events.multiplier(&"pay_multiplier", 20), 1.0, 0.001)
	assert_almost_eq(_company.events.multiplier(&"pay_multiplier", 21), 1.3, 0.001)
	_trigger(&"price_war", 20)
	assert_almost_eq(_company.events.multiplier(&"pay_multiplier", 21), 1.04, 0.001)


func test_rival_boost_raises_scores_without_passing_the_ceiling() -> void:
	var rival: NpcModel = _company.market.find_rival(&"groquette").latest()
	var before: float = rival.score(&"mmlol")
	for i: int in 30:
		_trigger(&"groquette_compute")
	var ceiling: float = _data.benches.find(&"mmlol").ceiling
	assert_gt(rival.score(&"mmlol"), before)
	assert_lte(rival.score(&"mmlol"), ceiling - 0.5)


func test_the_pigeon_release_lifts_roucoule_ai() -> void:
	var rival: NpcModel = _company.market.find_rival(&"roucoule_ai").latest()
	var before: float = rival.score(&"mmlol")
	_trigger(&"roucoule_release")
	assert_gt(rival.score(&"mmlol"), before, "Le pigeon monte au classement.")


func test_a_vibe_coded_deploy_takes_the_garage_down_and_the_agent_spends() -> void:
	_trigger(&"vibe_coded_deploy", 20)
	_company.events.apply_outages(_company.deployments(), 20)
	assert_true(_company.find_deployment(Company.HOME_DEPLOYMENT).is_down(), "Le script a éteint le garage.")
	var before: int = _company.ledger.balance_cents()
	_trigger(&"agent_shopping")
	assert_lt(_company.ledger.balance_cents(), before, "L'agent IA a fait les courses.")


func test_every_event_has_an_effect_and_lines() -> void:
	for def: EventDef in _data.events.all():
		assert_true(def.effect in EventDef.EFFECTS, String(def.id))
		assert_gt(def.lines.size(), 1, "%s mérite au moins deux annonces." % def.id)
		if def.effect in [&"rival_penalty", &"rival_boost"]:
			assert_not_null(_company.market.find_rival(def.target), String(def.id))
		if def.effect == &"provider_outage":
			assert_not_null(_data.providers.find(def.target), String(def.id))


func test_morale_events_need_a_team_and_move_morale() -> void:
	var heatwave: EventDef = _data.events.find(&"garage_heatwave")
	assert_true(heatwave.needs_team())
	_company.staff.add_special("Lou Batch", &"intern", &"suspiciously_normal", 1000, 0)
	var before: float = _company.staff.morale.value
	_trigger(&"garage_heatwave")
	assert_almost_eq(_company.staff.morale.value, before + heatwave.value, 0.001)
	_trigger(&"office_cat")
	assert_gt(_company.staff.morale.value, before + heatwave.value)


func test_morale_events_skip_a_company_without_staff() -> void:
	var saved: Dictionary[StringName, float] = {}
	for def: EventDef in _data.events.all():
		saved[def.id] = def.chance_per_day
		def.chance_per_day = 1.0 if def.needs_team() else 0.0
	var seen: bool = false
	for day: int in 40:
		var report: DayReport = DayReport.new()
		if _company.events.roll(_company, 30 + day, 0, report) != null:
			seen = true
	for def: EventDef in _data.events.all():
		def.chance_per_day = saved[def.id]
	assert_false(seen, "Sans équipe, pas d'histoire de moral.")


func test_new_events_hit_the_right_targets() -> void:
	var mega: NpcModel = _company.market.find_rival(&"mega").latest()
	var mega_before: float = mega.score(&"mmlol")
	_trigger(&"benchmark_leak")
	assert_lt(mega.score(&"mmlol"), mega_before, "Le benchmark de Mega a fuité.")
	var pomme: NpcModel = _company.market.find_rival(&"pomme").latest()
	var pomme_before: float = pomme.score(&"mmlol")
	_trigger(&"pomme_keynote")
	assert_gt(pomme.score(&"mmlol"), pomme_before, "La keynote fait monter Pomme.")
	_trigger(&"influencer_review", 20)
	assert_almost_eq(_company.events.multiplier(&"offers_multiplier", 21), 1.3, 0.001)
	var balance: int = _company.ledger.balance_cents()
	_trigger(&"dataset_sale")
	assert_gt(_company.ledger.balance_cents(), balance, "Les vieux logs se vendent.")
	balance = _company.ledger.balance_cents()
	_trigger(&"bug_bounty")
	_trigger(&"llm_wrote_contract")
	assert_lt(_company.ledger.balance_cents(), balance, "La prime et le contrat coûtent cher.")


func test_machine_events_only_hit_players_who_have_machines() -> void:
	var star: EventDef = _data.events.find(&"robot_star")
	var meme: EventDef = _data.events.find(&"assistant_meme")
	assert_not_null(star)
	assert_false(star.fits(_company), "Pas de robot star sans robots.")
	assert_false(meme.fits(_company), "Pas de mème sans abonnés.")
	for def: EventDef in _data.events.all():
		if def.requires != null:
			assert_true(GoalCondition.TYPES.has(def.requires.type), "Prérequis connu pour %s" % def.id)
	var report: DayReport = _trigger(&"gadget_recall")
	assert_true(report.lines[-1].contains("€"), "Le montant du rappel est écrit dans la phrase.")
