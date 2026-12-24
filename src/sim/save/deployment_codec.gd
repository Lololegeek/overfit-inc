class_name DeploymentCodec
extends RefCounted
## Machine (et sa location éventuelle) ⇄ dictionnaire de sauvegarde. Le GPU
## est retrouvé dans le catalogue par son identifiant.


static func encode(deployment: Deployment) -> Dictionary:
	var result: Dictionary = {
		"id": String(deployment.id), "name": deployment.name, "gpu": String(deployment.gpu.id),
		"gpu_count": deployment.gpu_count, "model_id": String(deployment.model_id), "quant_id": String(deployment.quant_id),
		"site_id": String(deployment.site_id), "purchase_cents": deployment.purchase_cents,
		"fail_factor": deployment.fail_factor,
	}
	if deployment.rental != null:
		var rental: Rental = deployment.rental
		result["rental"] = {
			"provider_id": String(rental.provider_id), "offer_id": String(rental.offer_id), "since_day": rental.since_day,
			"price_per_day_cents": rental.price_per_day_cents, "location_text": rental.location_text,
			"outages": rental.outages, "last_outage_day": rental.last_outage_day, "last_outage_text": rental.last_outage_text,
		}
	return result


## Null si le GPU n'existe plus dans le catalogue.
static func decode(data: Dictionary, gpus: GpuCatalog) -> Deployment:
	var gpu: GpuSpec = gpus.find(SaveRead.id(data, "gpu"))
	if gpu == null:
		return null
	var deployment: Deployment = Deployment.new(SaveRead.id(data, "id"), SaveRead.text(data, "name"), gpu,
			maxi(1, SaveRead.int_of(data, "gpu_count", 1)))
	deployment.model_id = SaveRead.id(data, "model_id")
	deployment.quant_id = SaveRead.id(data, "quant_id")
	deployment.site_id = SaveRead.id(data, "site_id")
	deployment.purchase_cents = SaveRead.int_of(data, "purchase_cents")
	deployment.fail_factor = SaveRead.float_of(data, "fail_factor", 1.0)
	if data.has("rental"):
		var raw: Dictionary = SaveRead.dict(data, "rental")
		var rental: Rental = Rental.new(SaveRead.id(raw, "provider_id"), SaveRead.id(raw, "offer_id"),
				SaveRead.int_of(raw, "since_day"), SaveRead.int_of(raw, "price_per_day_cents"), SaveRead.text(raw, "location_text"))
		rental.outages = SaveRead.int_of(raw, "outages")
		rental.last_outage_day = SaveRead.int_of(raw, "last_outage_day", -1)
		rental.last_outage_text = SaveRead.text(raw, "last_outage_text")
		deployment.rental = rental
	return deployment
