class_name RentalDesk
extends RefCounted
## Vie d'un serveur loué : la signature, puis chaque soir le loyer, les pannes,
## les frais surprise et les réponses du support. Tout est tiré avec le RNG de
## la partie, donc reproductible avec le seed.

const ID_PREFIX: String = "rent_"


## Crée la machine louée (le matériel livré, pas celui de la vitrine).
static func open(offer: ServerOffer, provider: Provider, number: int, day: int, rng: RngService,
		price_cents: int = -1) -> Deployment:
	var deployment: Deployment = Deployment.new(StringName("%s%d" % [ID_PREFIX, number]),
			"%s n°%d" % [_short_name(provider), number], offer.gpu, offer.gpu_count)
	deployment.rental = Rental.new(provider.id, offer.id, day, offer.price_per_day_cents if price_cents < 0 else price_cents,
			Provider.pick_line(provider.location_lines, rng))
	return deployment


## Tire les pannes du jour, avant que les contrats soient réglés.
static func roll_outages(deployments: Array[Deployment], providers: ProviderCatalog, rng: RngService,
		day: int, report: DayReport, multipliers: Dictionary[StringName, float] = {}) -> void:
	for deployment: Deployment in deployments:
		if not deployment.is_rented():
			continue
		var provider: Provider = providers.find(deployment.rental.provider_id)
		if provider == null or not rng.chance(provider.outage_chance_per_day * float(multipliers.get(provider.id, 1.0))):
			continue
		var reason: String = Provider.pick_line(provider.outage_lines, rng)
		deployment.down_reason = reason
		deployment.rental.record_outage(day, reason)
		report.outages += 1
		report.lines.append("Panne chez %s (%s) : %s" % [provider.name, deployment.name, reason])
		report.lines.append(Provider.pick_line(provider.support_lines, rng))


## Paie les loyers, rembourse ou « dédommage » les pannes, et facture les surprises.
static func charge(deployments: Array[Deployment], providers: ProviderCatalog, rng: RngService,
		ledger: Ledger, tick: int, report: DayReport) -> void:
	for deployment: Deployment in deployments:
		if not deployment.is_rented():
			continue
		var provider: Provider = providers.find(deployment.rental.provider_id)
		var rent: int = deployment.rental.price_per_day_cents
		if rent > 0:
			ledger.debit(rent, &"hosting", "Location : %s" % deployment.name, tick)
			report.add_expense(rent, "Location %s : %s" % [deployment.name, Money.format_signed(-rent)])
		if provider == null:
			continue
		if deployment.is_down():
			_compensate(deployment, provider, rent, ledger, tick, report)
		if provider.surprise_fee_chance_per_day > 0.0 and rng.chance(provider.surprise_fee_chance_per_day):
			var fee: int = rng.next_int_range(provider.surprise_fee_cents.x, provider.surprise_fee_cents.y)
			if fee > 0:
				var label: String = Provider.pick_line(provider.surprise_fee_lines, rng)
				ledger.debit(fee, &"hosting_fee", "%s : %s" % [provider.name, label], tick)
				report.add_expense(fee, "Frais surprise %s, « %s » : %s" % [provider.name, label, Money.format_signed(-fee)])


static func clear_outages(deployments: Array[Deployment]) -> void:
	for deployment: Deployment in deployments:
		deployment.down_reason = ""


static func _compensate(deployment: Deployment, provider: Provider, rent: int, ledger: Ledger, tick: int,
		report: DayReport) -> void:
	if provider.refunds_outages and rent > 0:
		ledger.credit(rent, &"hosting_refund", "Remboursement panne : %s" % deployment.name, tick)
		report.add_income(rent, "%s rembourse la journée de panne : %s" % [provider.name, Money.format_signed(rent)])
	elif provider.compensation_cents > 0:
		var amount: int = provider.compensation_cents
		ledger.credit(amount, &"hosting_refund", "Dédommagement : %s" % provider.name, tick)
		report.add_income(amount, "%s vous dédommage de %s. Pour se faire pardonner, sans doute." % [
			provider.name, Money.format(amount)])


## « Nimbus Cloud » → « Nimbus », « Alibubba Cloud ULTRA PRO MAX » → « Alibubba ».
static func _short_name(provider: Provider) -> String:
	return provider.name.get_slice(" ", 0)
