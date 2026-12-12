class_name OsApps
extends RefCounted
## Catalogue des applications installées sur le PC du garage, dans l'ordre des
## icônes du bureau et du menu Démarrer.

const CLIENT_HUB: StringName = &"client_hub"
const GPU_MANAGER: StringName = &"gpu_manager"
const BANK: StringName = &"bank"
const CLOUD_SHOP: StringName = &"cloud_shop"


static func all() -> Array[OsApp]:
	return [
		OsApp.new(CLIENT_HUB, "ClientHub", "Contrats et offres des clients", "CH",
				Color(0.36, 0.56, 0.98), Vector2(980, 700), ContractsPage),
		OsApp.new(GPU_MANAGER, "GPU Manager", "Machine, modèle et quantification", "GPU",
				Color(0.32, 0.74, 0.5), Vector2(900, 560), MachinePage),
		OsApp.new(BANK, "Banque", "Trésorerie, bilan et transactions", "€",
				Color(0.93, 0.66, 0.26), Vector2(920, 660), FinancePage),
		OsApp.new(CLOUD_SHOP, "CloudShop", "Louer des serveurs chez les hébergeurs", "VPS",
				Color(0.66, 0.5, 0.98), Vector2(980, 720), HostingPage),
	]


static func find(app_id: StringName) -> OsApp:
	for app: OsApp in all():
		if app.id == app_id:
			return app
	return null
