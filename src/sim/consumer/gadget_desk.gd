class_name GadgetDesk
extends RefCounted
## Ce qu'on fait des gadgets IA : les concevoir, commander des lots à l'usine,
## régler le prix, et leur journée (livraisons, ventes, défauts, nouveaux
## abonnés pour l'assistant qui vit dedans).

const STORY_CHANCE: float = 0.12
const MAX_OPTIONS: int = 3


# --- Actions du joueur --------------------------------------------------------

static func design(company: Company, name: String, form_id: StringName, options: Array[StringName],
		assistant_id: int, price_cents: int, tick: int, day: int = 0) -> String:
	var settings: GadgetSettings = company.data.consumer.gadgets
	var store: ConsumerStore = company.store
	if company.is_bankrupt():
		return "Une entreprise en faillite ne conçoit plus de gadget."
	if settings.min_tier > company.tier.index:
		return "Les gadgets demandent le palier « %s »." % company.data.tiers.at(settings.min_tier).name
	var form: GadgetForm = settings.find_form(form_id)
	if form == null:
		return "Choisissez une forme de gadget."
	if form.min_tier > company.tier.index:
		return "%s demande le palier « %s »." % [form.name, company.data.tiers.at(form.min_tier).name]
	for option_id: StringName in options:
		if settings.find_option(option_id) == null:
			return "Option inconnue."
	if options.size() > MAX_OPTIONS:
		return "Pas plus de %d options : il faut bien que ça rentre dans la boîte." % MAX_OPTIONS
	if store.find_assistant(assistant_id) == null:
		return "Le gadget a besoin d'un assistant qui vive dedans (appli Persona)."
	if price_cents <= 0:
		return "Fixez un prix de vente."
	if store.gadgets.size() >= settings.max_designs:
		return "Pas plus de %d gadgets : l'usine ne sait plus lequel est lequel." % settings.max_designs
	var clean: String = name.strip_edges().left(24)
	if clean.is_empty():
		return "Donnez un nom à votre gadget."
	if not company.sandbox and not company.ledger.can_afford(settings.design_cents):
		return "Pas assez d'argent : le prototype coûte %s." % Money.format(settings.design_cents)
	if settings.design_cents > 0:
		company.ledger.debit(settings.design_cents, &"consumer", "Prototype du gadget « %s »" % clean, tick)
	var gadget: Gadget = Gadget.new()
	gadget.id = store.next_gadget_id
	store.next_gadget_id += 1
	gadget.name = clean
	gadget.form_id = form_id
	gadget.options = options.duplicate()
	gadget.assistant_id = assistant_id
	gadget.price_cents = price_cents
	store.gadgets.append(gadget)
	if gadget.id == 1:
		company.mailbox.add(ConsumerMail.first_gadget(clean, settings.factory, day))
	return ""


## Commande un lot à l'usine : payé tout de suite, livré dans quelques jours.
static func order(company: Company, gadget_id: int, units: int, day: int, tick: int) -> String:
	var settings: GadgetSettings = company.data.consumer.gadgets
	var gadget: Gadget = company.store.find_gadget(gadget_id)
	if gadget == null:
		return "Gadget inconnu."
	if not units in settings.batch_steps:
		return "Taille de lot non proposée."
	if company.is_bankrupt():
		return "Une entreprise en faillite ne commande plus rien."
	var cost: int = ConsumerMarket.batch_cost_cents(settings, gadget, units)
	if not company.sandbox and not company.ledger.can_afford(cost):
		return "Pas assez d'argent : ce lot coûte %s." % Money.format(cost)
	company.ledger.debit(cost, &"consumer", "%d × %s (%s)" % [units, gadget.name, settings.factory], tick)
	gadget.batches.append({"day": day + settings.lead_days, "units": units})
	return ""


static func set_price(company: Company, gadget_id: int, price_cents: int) -> String:
	var gadget: Gadget = company.store.find_gadget(gadget_id)
	if gadget == null:
		return "Gadget inconnu."
	if price_cents <= 0:
		return "Fixez un prix de vente."
	gadget.price_cents = price_cents
	return ""


static func set_on_sale(company: Company, gadget_id: int, on_sale: bool) -> String:
	var gadget: Gadget = company.store.find_gadget(gadget_id)
	if gadget == null:
		return "Gadget inconnu."
	gadget.on_sale = on_sale
	return ""


## Arrête un gadget : le stock part au recyclage, les lots en route sont perdus.
static func remove(company: Company, gadget_id: int) -> String:
	var gadget: Gadget = company.store.find_gadget(gadget_id)
	if gadget == null:
		return "Gadget inconnu."
	company.store.gadgets.erase(gadget)
	return ""


## Prix proposés dans l'appli : de la moitié au triple du prix de base, par paliers ronds.
static func price_steps_cents(settings: GadgetSettings, form_id: StringName, options: Array[StringName]) -> Array[int]:
	var base: int = ConsumerMarket.base_price_cents(settings, form_id, options)
	var result: Array[int] = []
	for ratio: float in [0.5, 0.7, 0.85, 1.0, 1.2, 1.5, 2.0, 3.0]:
		var euros: int = maxi(1, roundi(base * ratio / Provider.CENTS_PER_EURO))
		if euros > 20:
			euros = roundi(euros / 10.0) * 10 - 1
		var cents: int = euros * Provider.CENTS_PER_EURO
		if not cents in result:
			result.append(cents)
	return result


# --- Temps --------------------------------------------------------------------

static func end_day(company: Company, store: ConsumerStore, day: int, tick: int, report: DayReport) -> void:
	var settings: GadgetSettings = company.data.consumer.gadgets
	var company_appeal: float = ProductMarket.appeal(company.reputation.value(), company.funding.hype)
	for gadget: Gadget in store.gadgets:
		_deliver(settings, gadget, day, report)
	# Les lots promis aux revendeurs partent avant les ventes du jour.
	store.retail.end_day(company, store, day, tick, report)
	for gadget: Gadget in store.gadgets:
		_sell(company, settings, store, gadget, company_appeal, tick, report)
		_maybe_defect(company, settings, store, gadget, report)


static func _deliver(settings: GadgetSettings, gadget: Gadget, day: int, report: DayReport) -> void:
	var arrived: int = 0
	var waiting: Array[Dictionary] = []
	for batch: Dictionary in gadget.batches:
		if int(batch.get("day", 0)) <= day + 1:
			arrived += int(batch.get("units", 0))
		else:
			waiting.append(batch)
	gadget.batches = waiting
	if arrived > 0:
		gadget.stock += arrived
		report.lines.append("Livraison de l'%s : %d %s arrivent au garage dans des cartons qui sentent le plastique neuf." % [
				settings.factory, arrived, gadget.name])


static func _sell(company: Company, settings: GadgetSettings, store: ConsumerStore, gadget: Gadget,
		company_appeal: float, tick: int, report: DayReport) -> void:
	gadget.last_sold = 0
	gadget.last_revenue_cents = 0
	var assistant: ConsumerAssistant = store.find_assistant(gadget.assistant_id)
	var quality: float = company.products.quality_on(company, assistant.deployment_id) if assistant != null else 0.0
	var products: ProductSettings = company.data.products
	gadget.last_fair_cents = ConsumerMarket.gadget_fair_cents(settings, products, gadget, quality)
	if not gadget.on_sale:
		gadget.last_demand = 0.0
		return
	gadget.last_demand = ConsumerMarket.demand(settings, products, gadget, quality, company_appeal,
			company.tier.index, assistant != null and assistant.online)
	var wanted: float = gadget.last_demand + gadget.demand_carry
	var sold: int = mini(gadget.stock, floori(wanted))
	gadget.demand_carry = minf(wanted - sold, 1.0) if gadget.stock > sold else 0.0
	if sold <= 0:
		return
	gadget.stock -= sold
	gadget.sold_total += sold
	gadget.last_sold = sold
	gadget.last_revenue_cents = sold * gadget.price_cents
	gadget.earned_cents += gadget.last_revenue_cents
	company.ledger.credit(gadget.last_revenue_cents, &"consumer", "Ventes : %d × %s" % [sold, gadget.name], tick)
	report.add_income(gadget.last_revenue_cents, "Gadget « %s » : %d vendus, %s" % [gadget.name, sold, Money.format_signed(gadget.last_revenue_cents)])
	if assistant != null:
		assistant.users += sold * settings.activation
	if gadget.stock == 0:
		report.lines.append("Rupture de stock de %s ! Les gens font la queue devant le garage avec des tentes." % gadget.name)
	elif store.rng.chance(STORY_CHANCE) and not settings.stories.is_empty():
		report.lines.append(_fill(Provider.pick_line(settings.stories, store.rng), gadget, settings))


static func _maybe_defect(company: Company, settings: GadgetSettings, store: ConsumerStore, gadget: Gadget, report: DayReport) -> void:
	if gadget.sold_total <= 0 and gadget.stock <= 0:
		return
	var pool: Array[ConsumerIncident] = settings.defects.duplicate()
	for option_id: StringName in gadget.options:
		var option: GadgetOption = settings.find_option(option_id)
		if option != null:
			pool.append_array(option.incidents)
	var chance: float = settings.defect_chance * (1.0 + 0.25 * gadget.options.size())
	if pool.is_empty() or not store.rng.chance(chance):
		return
	var incident: ConsumerIncident = pool[store.rng.next_int_range(0, pool.size() - 1)]
	match incident.effect:
		ConsumerIncident.RECALL:
			gadget.stock = roundi(gadget.stock * maxf(0.0, 1.0 - incident.value))
		ConsumerIncident.REPUTATION:
			report.reputation_delta += company.reputation.change(incident.value)
		ConsumerIncident.HYPE:
			company.funding.add_hype(incident.value)
		ConsumerIncident.USERS:
			var assistant: ConsumerAssistant = store.find_assistant(gadget.assistant_id)
			if assistant != null:
				assistant.users *= maxf(0.0, 1.0 - incident.value)
	report.lines.append(_fill(Provider.pick_line(incident.lines, store.rng), gadget, settings))


static func _fill(text: String, gadget: Gadget, settings: GadgetSettings) -> String:
	return text.replace("{gadget}", gadget.name).replace("{factory}", settings.factory)
