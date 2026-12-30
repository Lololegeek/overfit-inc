class_name OsApps
extends RefCounted
## Catalogue des applications installées sur le PC du garage, dans l'ordre des
## icônes du bureau et du menu Démarrer.

const CLIENT_HUB: StringName = &"client_hub"
const GPU_MANAGER: StringName = &"gpu_manager"
const BANK: StringName = &"bank"
const CLOUD_SHOP: StringName = &"cloud_shop"
const LEADERBOARD: StringName = &"leaderboard"
const MAIL: StringName = &"mail"
const SAVES: StringName = &"saves"
const GOALS: StringName = &"goals"
const LAB: StringName = &"lab"
const MATOS: StringName = &"matos"
const LINKEDOUT: StringName = &"linkedout"
const PITCHR: StringName = &"pitchr"
const OVERFIT_CLOUD: StringName = &"overfit_cloud"
const FOLIES: StringName = &"folies"
const PIOUPIOU: StringName = &"pioupiou"
const ROBOFAB: StringName = &"robofab"
const AGENTOPS: StringName = &"agentops"
const PERSONA: StringName = &"persona"
const BIDULE: StringName = &"bidule"
const MONTE_TOUT: StringName = &"monte_tout"
const GRATTE_CLOUD: StringName = &"gratte_cloud"


static func all() -> Array[OsApp]:
	return [
		OsApp.new(MAIL, "Mail", "Les mails des clients, des hébergeurs et du comptable", "@",
				Color(0.3, 0.78, 0.82), Vector2(1020, 700), MailPage),
		OsApp.new(GOALS, "Objectifs", "Du garage au numéro 1 mondial, étape par étape", "OBJ",
				Color(0.95, 0.5, 0.55), Vector2(760, 640), GoalsPage),
		OsApp.new(CLIENT_HUB, "ClientHub", "Contrats et offres des clients", "CH",
				Color(0.36, 0.56, 0.98), Vector2(980, 700), ContractsPage),
		OsApp.new(GPU_MANAGER, "GPU Manager", "Machine, modèle et quantification", "GPU",
				Color(0.32, 0.74, 0.5), Vector2(900, 560), MachinePage),
		OsApp.new(OVERFIT_CLOUD, "Overfit Cloud", "API au token et chatbot à abonnements", "API",
				Color(0.3, 0.86, 0.98), Vector2(960, 780), ProductsPage),
		OsApp.new(LAB, "Labo", "Entraîner vos propres modèles", "LAB",
				Color(0.4, 0.86, 0.72), Vector2(960, 760), LabPage),
		OsApp.new(PERSONA, "Persona", "Vendre votre propre assistant IA au grand public", "PA",
				Color(0.96, 0.46, 0.7), Vector2(980, 800), PersonaPage),
		OsApp.new(BIDULE, "Bidule", "Concevoir et fabriquer des gadgets IA à vendre", "GAD",
				Color(0.48, 0.66, 1.0), Vector2(980, 800), GadgetsPage),
		OsApp.new(AGENTOPS, "AgentOps", "Des agents IA autonomes qui bossent pour vous", "AG",
				Color(0.55, 0.9, 0.55), Vector2(980, 800), AgentsPage),
		OsApp.new(ROBOFAB, "RoboFab", "Concevoir et fabriquer des robots qui tournent avec l'IA", "BOT",
				Color(0.98, 0.7, 0.28), Vector2(980, 800), RobotsPage),
		OsApp.new(BANK, "Banque", "Trésorerie, bilan et transactions", "€",
				Color(0.93, 0.66, 0.26), Vector2(920, 660), FinancePage),
		OsApp.new(CLOUD_SHOP, "CloudShop", "Louer des serveurs chez les hébergeurs", "VPS",
				Color(0.66, 0.5, 0.98), Vector2(980, 720), HostingPage),
		OsApp.new(MATOS, "Matos", "Acheter son matériel, ses lieux, son datacenter", "HW",
				Color(0.98, 0.56, 0.3), Vector2(980, 760), InfraPage),
		OsApp.new(MONTE_TOUT, "Monte-Tout", "Le magasin de composants : PC, serveurs et robots à monter", "KIT",
				Color(1.0, 0.82, 0.3), Vector2(1000, 800), BuildShopPage),
		OsApp.new(LINKEDOUT, "LinkedOut", "Embaucher (et parfois regretter)", "in",
				Color(0.36, 0.62, 1.0), Vector2(900, 760), StaffPage),
		OsApp.new(PITCHR, "Pitchr", "Lever des fonds et entrer en Bourse", "$",
				Color(0.95, 0.4, 0.72), Vector2(920, 780), FundingPage),
		OsApp.new(PIOUPIOU, "Pioupiou", "Le réseau social où tout le monde parle de vous", "pio",
				Color(0.45, 0.8, 1.0), Vector2(820, 760), PioupiouPage),
		OsApp.new(GRATTE_CLOUD, "Gratte-Cloud", "Bâtir votre siège, étage par étage, un choix à la fois", "TOUR",
				Color(0.42, 0.78, 0.98), Vector2(1000, 800), TowerPage),
		OsApp.new(FOLIES, "Folies", "Mégaprojets de fin de partie, pour dépenser des millions", "!!",
				Color(0.98, 0.42, 0.36), Vector2(920, 760), MegaprojectsPage),
		OsApp.new(LEADERBOARD, "Classements", "Benchs, concurrents et palmarès de la saison", "#1",
				Color(0.96, 0.78, 0.3), Vector2(940, 700), LeaderboardPage),
		OsApp.new(SAVES, "Sauvegardes", "Enregistrer et charger la partie", "SAV",
				Color(0.55, 0.6, 0.7), Vector2(760, 520), SavesPage),
	]


static func find(app_id: StringName) -> OsApp:
	for app: OsApp in all():
		if app.id == app_id:
			return app
	return null
