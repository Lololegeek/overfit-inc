class_name ServerShop
extends RefCounted
## Achat, revente et pannes du matériel possédé. Pas de loyer : on paie le
## matériel une fois, puis l'électricité (multipliée par le PUE du lieu),
## l'entretien du lieu et les réparations.


## Prix d'un serveur neuf : les GPU, plus le châssis.
static func build_price_cents(settings: InfraSettings, gpu: GpuSpec, count: int, price_multiplier: float = 1.0) -> int:
	return roundi((gpu.price_eur * EconomySettings.CENTS_PER_EURO * count + settings.chassis_cents) * price_multiplier)


static func resale_cents(settings: InfraSettings, deployment: Deployment) -> int:
	return roundi(deployment.purchase_cents * settings.resale_ratio)


static func repair_cents(settings: InfraSettings, deployment: Deployment) -> int:
	return roundi(deployment.gpu.price_eur * EconomySettings.CENTS_PER_EURO * settings.repair_ratio)


## Monte le serveur (sans le payer : c'est l'entreprise qui débite).
static func build(infra: Infrastructure, site: SiteDef, gpu: GpuSpec, count: int, price_cents: int) -> Deployment:
	var number: int = infra.next_server_number
	var deployment: Deployment = Deployment.new(infra.next_server_id(), "%s n°%d" % [gpu.name, number], gpu, count)
	infra.next_server_number += 1
	deployment.site_id = site.id
	deployment.purchase_cents = price_cents
	return deployment


## Tire les pannes du matériel acheté (le PC du garage, lui, a tout survécu).
## `chance_multiplier` vient de l'équipe (les ingés MLOps évitent des pannes).
static func roll_failures(deployments: Array[Deployment], settings: InfraSettings, infra: Infrastructure,
		chance_multiplier: float, report: DayReport) -> Array[Deployment]:
	var failed: Array[Deployment] = []
	for deployment: Deployment in deployments:
		if not deployment.is_bought():
			continue
		var chance: float = clampf(deployment.gpu.failure_rate_per_day * deployment.gpu_count
				* deployment.fail_factor * chance_multiplier, 0.0, 0.9)
		if chance <= 0.0 or not infra.rng.chance(chance):
			continue
		var reason: String = Provider.pick_line(settings.failure_lines, infra.rng)
		deployment.down_reason = reason
		failed.append(deployment)
		report.outages += 1
		report.lines.append("Panne sur %s : %s" % [deployment.name, reason])
	return failed
