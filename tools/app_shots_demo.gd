class_name AppShotsDemo
extends RefCounted
## Partie « de démonstration » pour les captures d'applis : de l'argent, le
## palier Scale-up et un atelier de robots déjà en marche.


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
	company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4")
	var tools: Array[StringName] = [&"navigateur", &"carte"]
	company.agents.launch(company, "Claudette", &"sav", Company.HOME_DEPLOYMENT, &"semi", [], 0)
	company.agents.launch(company, "Super-Stagiaire.exe", &"community", Company.HOME_DEPLOYMENT, &"yolo", tools, 0)
	for day: int in 7:
		company.end_day(day + 1, 0)
	session.changed.emit()
