class_name SiteDeploy
extends RefCounted
## Charge un même modèle sur tous les serveurs possédés d'un lieu (le datacenter
## et ses 60 baies, sans les déployer un par un). Les serveurs où le modèle ne
## tient pas en VRAM gardent leur modèle actuel.

var site_name: String = ""
var loaded: Array[Deployment] = []
var skipped: Array[Deployment] = []
var error: String = ""


## Serveurs du joueur installés dans ce lieu (PC du garage compris s'il y est).
static func servers_at(company: Company, site_id: StringName) -> Array[Deployment]:
	var result: Array[Deployment] = []
	for deployment: Deployment in company.owned_servers():
		if deployment.site_id == site_id:
			result.append(deployment)
	return result


static func run(company: Company, site_id: StringName, model_id: StringName, quant_id: StringName) -> SiteDeploy:
	var result: SiteDeploy = SiteDeploy.new()
	var site: SiteDef = company.data.infra.find_site(site_id)
	var model: ModelSpec = company.find_model(model_id)
	var quant: Quantization = company.data.quantizations.find(quant_id)
	if site == null or not company.infra.owns(site_id):
		result.error = "Lieu inconnu."
		return result
	if model == null or quant == null:
		result.error = "Modèle ou quantification inconnu."
		return result
	result.site_name = site.name
	var servers: Array[Deployment] = servers_at(company, site_id)
	if servers.is_empty():
		result.error = "Aucun serveur dans %s." % site.name
		return result
	for deployment: Deployment in servers:
		var load: int = maxi(1, company.concurrent_on(deployment.id))
		var estimate: InferenceEstimate = InferencePerf.estimate(model, quant, deployment.gpu,
				deployment.gpu_count, Workload.new(load), company.data.perf)
		if estimate.fits:
			deployment.model_id = model_id
			deployment.quant_id = quant_id
			result.loaded.append(deployment)
		else:
			result.skipped.append(deployment)
	if result.loaded.is_empty():
		result.error = "%s en %s ne tient sur aucun serveur de %s." % [model.name, quant.label, site.name]
	return result


func summary(model_name: String, quant_label: String) -> String:
	if not error.is_empty():
		return error
	var text: String = "%s en %s chargé sur %d serveur%s de %s." % [model_name, quant_label, loaded.size(),
			"s" if loaded.size() > 1 else "", site_name]
	if not skipped.is_empty():
		text += " Trop gros pour %d autre%s : ils gardent leur modèle." % [skipped.size(), "s" if skipped.size() > 1 else ""]
	return text
