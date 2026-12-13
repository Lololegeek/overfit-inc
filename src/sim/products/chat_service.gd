class_name ChatService
extends RefCounted
## Le chatbot grand public : utilisateurs gratuits, abonnés Pro, prix de
## l'abonnement, quota gratuit et bilan de la dernière journée.
##
## Les abonnés paient chaque jour 1/30 de leur mois, même un jour de panne :
## mais ce jour-là, beaucoup résilient.

const DAYS_PER_MONTH: float = 30.0
## Conversion quotidienne maximale des gratuits vers Pro.
const MAX_CONVERSION: float = 0.2
## La qualité n'aide pas au-delà de ce multiple.
const MAX_QUALITY_FACTOR: float = 2.0

var online: bool = false
var deployment_id: StringName = &""
## Abonnement Pro, en centimes par mois.
var price_cents: int = 0
## Messages gratuits par jour et par utilisateur.
var free_quota: int = 0
var free_users: float = 0.0
var pro_users: float = 0.0
var load_slots: int = 0
var last_signups: int = 0
var last_conversions: int = 0
var last_departures: int = 0
var last_revenue_cents: int = 0
var last_ok: bool = true
var last_status: String = ""
var last_fair_cents: float = 0.0
var pro_history: Array[float] = []


func users() -> int:
	return roundi(free_users + pro_users)


## Revenu quotidien de l'abonnement (un trentième du mois par abonné).
func daily_revenue_cents() -> int:
	return roundi(pro_users * price_cents / DAYS_PER_MONTH) if online else 0


## Inscriptions, passages en Pro et charge du jour.
func plan(settings: ChatSettings, products: ProductSettings, quality: float, appeal: float, tier_index: int) -> void:
	var quality_factor: float = minf(products.quality_factor(quality), MAX_QUALITY_FACTOR)
	var market: float = settings.market_size * ProductMarket.tier_scale(tier_index, settings.tier_growth)
	var room: float = maxf(0.0, 1.0 - (free_users + pro_users) / market)
	var quota_ratio: float = float(free_quota) / settings.reference_free_quota
	var signups: float = settings.base_signups * appeal * quality_factor * sqrt(quota_ratio) * room
	last_fair_cents = ProductMarket.fair_price_cents(settings.reference_price_cents, quality, products)
	var conversion: float = clampf(settings.conversion * quality_factor / sqrt(quota_ratio)
			* ProductMarket.price_factor(price_cents, last_fair_cents, settings.price_elasticity), 0.0, MAX_CONVERSION)
	var conversions: float = free_users * conversion
	free_users = maxf(0.0, free_users + signups - conversions)
	pro_users += conversions
	last_signups = roundi(signups)
	last_conversions = roundi(conversions)
	var messages: float = free_users * mini(free_quota, settings.free_messages) + pro_users * settings.pro_messages
	load_slots = ProductMarket.slots_for(messages, settings.messages_per_slot)


## Encaisse les abonnements, puis applique les départs (bien plus nombreux un jour de panne).
func settle(settings: ChatSettings, result: SlaResult, ledger: Ledger, reputation: Reputation, tick: int, report: DayReport) -> void:
	last_ok = result.ok
	last_revenue_cents = daily_revenue_cents()
	if last_revenue_cents > 0:
		ledger.credit(last_revenue_cents, &"subscriptions", "%s : %d abonnés Pro" % [settings.name, roundi(pro_users)], tick)
		report.add_income(last_revenue_cents, "%s : %d abonnés Pro, %s" % [settings.name, roundi(pro_users), Money.format_signed(last_revenue_cents)])
	var extra: float = 0.0 if result.ok else settings.failure_churn
	var price_ratio: float = price_cents / maxf(last_fair_cents, 1.0)
	var free_left: float = free_users * (settings.free_churn + extra)
	var pro_left: float = pro_users * minf(settings.pro_churn * maxf(1.0, price_ratio) + extra, 1.0)
	free_users = maxf(0.0, free_users - free_left)
	pro_users = maxf(0.0, pro_users - pro_left)
	last_departures = roundi(free_left + pro_left)
	if result.ok:
		last_status = "En ligne"
	else:
		last_status = result.summary()
		reputation.change(settings.failure_reputation)
		report.lines.append("%s rame (%s) : %d utilisateurs claquent la porte." % [settings.name, last_status, last_departures])


func record_history(days: int) -> void:
	pro_history.append(pro_users)
	while pro_history.size() > days:
		pro_history.remove_at(0)


func to_dict() -> Dictionary:
	return {
		"online": online, "deployment_id": String(deployment_id), "price_cents": price_cents, "free_quota": free_quota,
		"free_users": free_users, "pro_users": pro_users, "load_slots": load_slots, "last_signups": last_signups,
		"last_conversions": last_conversions, "last_departures": last_departures,
		"last_revenue_cents": last_revenue_cents, "last_ok": last_ok, "last_status": last_status,
		"last_fair_cents": last_fair_cents, "pro_history": pro_history.duplicate(),
	}


func load_dict(data: Dictionary) -> void:
	online = SaveRead.bool_of(data, "online")
	deployment_id = SaveRead.id(data, "deployment_id")
	price_cents = SaveRead.int_of(data, "price_cents", price_cents)
	free_quota = maxi(1, SaveRead.int_of(data, "free_quota", free_quota))
	free_users = maxf(0.0, SaveRead.float_of(data, "free_users"))
	pro_users = maxf(0.0, SaveRead.float_of(data, "pro_users"))
	load_slots = maxi(0, SaveRead.int_of(data, "load_slots"))
	last_signups = SaveRead.int_of(data, "last_signups")
	last_conversions = SaveRead.int_of(data, "last_conversions")
	last_departures = SaveRead.int_of(data, "last_departures")
	last_revenue_cents = SaveRead.int_of(data, "last_revenue_cents")
	last_ok = SaveRead.bool_of(data, "last_ok", true)
	last_status = SaveRead.text(data, "last_status")
	last_fair_cents = SaveRead.float_of(data, "last_fair_cents")
	pro_history = SaveRead.floats(data, "pro_history")
