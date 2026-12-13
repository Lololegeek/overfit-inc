class_name ApiService
extends RefCounted
## L'API publique facturée au token : son prix, son quota, ses développeurs et
## le bilan de la dernière journée.
##
## Chaque soir : `plan` calcule la demande et la charge servie, la machine est
## vérifiée avec toute sa charge, puis `settle` encaisse ou fait fuir les devs.

const TOKENS_PER_MILLION: float = 1e6

var online: bool = false
var deployment_id: StringName = &""
## Prix en centimes par million de tokens (prompt et réponse confondus).
var price_cents: int = 0
## Requêtes simultanées accordées à l'API (0 = illimité).
var quota: int = 0
var developers: float = 0.0
## Requêtes simultanées servies : la charge que l'API impose à sa machine.
var load_slots: int = 0
var last_requests: int = 0
var last_rejected: int = 0
var last_revenue_cents: int = 0
var last_ok: bool = true
var last_status: String = ""
## Prix juste du dernier soir, pour l'affichage.
var last_fair_cents: float = 0.0
var revenue_history: Array[float] = []


## Demande du jour et part servie, selon la qualité du modèle et l'attrait de l'entreprise.
func plan(settings: ApiSettings, products: ProductSettings, quality: float, appeal: float, tier_index: int) -> void:
	last_fair_cents = ProductMarket.fair_price_cents(settings.reference_price_cents, quality, products)
	var target: float = settings.base_developers * appeal * ProductMarket.tier_scale(tier_index, settings.tier_growth) \
			* ProductMarket.price_factor(price_cents, last_fair_cents, settings.price_elasticity)
	developers = maxf(0.0, developers + (target - developers) * settings.adoption_rate)
	var demand: int = roundi(developers * settings.requests_per_developer)
	var demand_slots: int = ProductMarket.slots_for(demand, settings.requests_per_slot)
	load_slots = demand_slots if quota <= 0 else mini(demand_slots, quota)
	last_requests = demand if load_slots == demand_slots else mini(demand, load_slots * settings.requests_per_slot)
	last_rejected = demand - last_requests


## Encaisse les tokens servis si la machine a tenu, sinon perd des développeurs.
func settle(settings: ApiSettings, result: SlaResult, ledger: Ledger, reputation: Reputation, tick: int, report: DayReport) -> void:
	last_ok = result.ok
	var demand: int = last_requests + last_rejected
	if result.ok:
		last_revenue_cents = roundi(last_requests * settings.tokens_per_request() / TOKENS_PER_MILLION * price_cents)
		if last_revenue_cents > 0:
			ledger.credit(last_revenue_cents, &"api", "%s : %s requêtes" % [settings.name, last_requests], tick)
			report.add_income(last_revenue_cents, "%s : %d requêtes servies, %s" % [settings.name, last_requests, Money.format_signed(last_revenue_cents)])
		if last_rejected > 0 and demand > 0:
			developers *= 1.0 - settings.rejection_churn * float(last_rejected) / demand
			report.lines.append("%s : %d requêtes refusées par le quota. Les devs râlent." % [settings.name, last_rejected])
		last_status = "En ligne"
	else:
		last_revenue_cents = 0
		developers *= 1.0 - settings.failure_churn
		reputation.change(settings.failure_reputation)
		last_status = result.summary()
		report.lines.append("%s en carafe (%s) : aucune requête facturée, des devs partent." % [settings.name, last_status])


func record_history(days: int) -> void:
	revenue_history.append(float(last_revenue_cents))
	while revenue_history.size() > days:
		revenue_history.remove_at(0)


func to_dict() -> Dictionary:
	return {
		"online": online, "deployment_id": String(deployment_id), "price_cents": price_cents, "quota": quota,
		"developers": developers, "load_slots": load_slots, "last_requests": last_requests,
		"last_rejected": last_rejected, "last_revenue_cents": last_revenue_cents, "last_ok": last_ok,
		"last_status": last_status, "last_fair_cents": last_fair_cents, "revenue_history": revenue_history.duplicate(),
	}


func load_dict(data: Dictionary) -> void:
	online = SaveRead.bool_of(data, "online")
	deployment_id = SaveRead.id(data, "deployment_id")
	price_cents = SaveRead.int_of(data, "price_cents", price_cents)
	quota = maxi(0, SaveRead.int_of(data, "quota"))
	developers = maxf(0.0, SaveRead.float_of(data, "developers"))
	load_slots = maxi(0, SaveRead.int_of(data, "load_slots"))
	last_requests = SaveRead.int_of(data, "last_requests")
	last_rejected = SaveRead.int_of(data, "last_rejected")
	last_revenue_cents = SaveRead.int_of(data, "last_revenue_cents")
	last_ok = SaveRead.bool_of(data, "last_ok", true)
	last_status = SaveRead.text(data, "last_status")
	last_fair_cents = SaveRead.float_of(data, "last_fair_cents")
	revenue_history = SaveRead.floats(data, "revenue_history")
