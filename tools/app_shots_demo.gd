class_name AppShotsDemo
extends RefCounted
## Partie « de démonstration » pour les captures d'applis : de l'argent, le
## palier Scale-up et un atelier de robots déjà en marche,
## deux assistants vendus au public et trois gadgets IA en rayon.


static func fill(session: GameSession) -> void:
	var company: Company = session.company
	company.ledger.credit(500_000_00, &"demo", "Démo", 0)
	company.tier.index = mini(3, session.data.tiers.size() - 1)
	var robots: Robots = company.robots
	robots.design(company, "Aspirator Prime", &"aspi", &"menage", &"gemmo_2_2b", &"q6")
	robots.design(company, "Chien-Chien Kévin", &"chien", &"promenade", &"qwan_2_5_7b", &"q8")
	robots.design(company, "Jean-Claude Barista", &"humanoide", &"cafe", &"qwan_2_5_32b", &"q8")
	robots.design(company, "Pioupiou Express", &"drone", &"livraison", &"qwan_2_5_7b", &"q5")
	robots.design(company, "Bras Cassé Junior", &"bras", &"usine", &"phee_4_14b", &"q8")
	robots.design(company, "Mécha-Keynote", &"mecha", &"salon", &"lama_3_1_70b", &"q8")
	for line: RobotLine in robots.lines:
		robots.build(company, line.id, 6, 1, 0)
		line.prototype = true
		line.experience = 8 * line.id
	company.goals.enabled = false
	company.ledger.credit(30_000_000_00, &"demo", "Démo", 0)
	robots.agencies.open_agency(company, &"lille", 0)
	robots.agencies.open_agency(company, &"vegas", 0)
	company.tower.floors.assign([&"kebab_xxl", &"agent_call_center", &"robot_canteen"])
	company.tower.start(company, 3, &"stream_studio", 5, 0)
	company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var tools: Array[StringName] = [&"navigateur", &"carte"]
	company.agents.launch(company, "Ginette", &"sav", Company.HOME_DEPLOYMENT, &"semi", [], 0)
	company.agents.launch(company, "Super-Stagiaire.exe", &"community", Company.HOME_DEPLOYMENT, &"yolo", tools, 0)
	AssistantDesk.launch(company, "Brioche", &"compagnon", [&"agenda", &"courses", &"memoire"],
			Company.HOME_DEPLOYMENT, 1000, 0)
	AssistantDesk.launch(company, "Firmin", &"majordome", [&"mails", &"maison"], Company.HOME_DEPLOYMENT, 1500, 0)
	var settings: GadgetSettings = session.data.consumer.gadgets
	var store: ConsumerStore = company.store
	var charm: Array[StringName] = [&"oled", &"reseau", &"doudou"]
	GadgetDesk.design(company, "Bibou", &"breloque", charm, store.assistants[0].id,
			GadgetDesk.price_steps_cents(settings, &"breloque", charm)[3], 0)
	var glasses: Array[StringName] = [&"camera", &"micro"]
	GadgetDesk.design(company, "Zieuteur 3000", &"lunettes", glasses, store.assistants[1].id,
			GadgetDesk.price_steps_cents(settings, &"lunettes", glasses)[3], 0)
	var plush: Array[StringName] = [&"batterie"]
	GadgetDesk.design(company, "Doudou Firmin", &"peluche", plush, store.assistants[1].id,
			GadgetDesk.price_steps_cents(settings, &"peluche", plush)[4], 0)
	for gadget: Gadget in store.gadgets:
		GadgetDesk.order(company, gadget.id, 1000, 0, 0)
	for day: int in 7:
		company.end_day(day + 1, 0)
	session.changed.emit()
