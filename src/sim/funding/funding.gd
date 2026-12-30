class_name Funding
extends RefCounted
## Levées de fonds et Bourse : la hype, les tours déjà levés, la part du
## capital qui vous reste, puis le cours de l'action une fois en Bourse.
##
## L'argent levé ne compte pas pour les paliers : on grandit en gagnant de
## l'argent, pas en en levant.

const MAX_HYPE: float = 100.0
const RNG_SALT: int = 0xF0D5
const HISTORY_DAYS: int = 60
const MIN_CHANCE: float = 0.05
const MAX_CHANCE: float = 0.95

var hype: float = 0.0
## Prochaine levée (indice dans les réglages).
var round_index: int = 0
## Part du capital encore détenue par le joueur.
var ownership: float = 1.0
var raised_total_cents: int = 0
## Pas de pitch avant ce jour.
var cooldown_until_day: int = 0
var is_public: bool = false
## Cours de l'action en centimes (flottant pour suivre les petites variations).
var share_price: float = 0.0
var share_history: Array[float] = []
var rng: RngService


static func create(settings: FundingSettings, seed_value: int) -> Funding:
	var funding: Funding = Funding.new()
	funding.hype = settings.starting_hype
	funding.rng = RngService.new(seed_value ^ RNG_SALT)
	return funding


func add_hype(amount: float) -> void:
	hype = clampf(hype + amount, 0.0, MAX_HYPE)


func rounds_done() -> int:
	return round_index


func next_round(settings: FundingSettings) -> FundingRound:
	if round_index >= settings.rounds.size():
		return null
	return settings.rounds[round_index]


## Pourquoi on ne peut pas pitcher aujourd'hui, ou "".
func blocker(company: Company, day: int) -> String:
	var round_def: FundingRound = next_round(company.data.funding)
	if is_public or round_def == null:
		return "Vous êtes déjà en Bourse. Les investisseurs vous appellent, maintenant, plus l'inverse."
	if round_def.min_tier > company.tier.index:
		return "Pour une %s, il faut être %s. Les investisseurs veulent des chiffres, pas des rêves (enfin, un peu des deux)." % [
				round_def.name, company.data.tiers.at(round_def.min_tier).name]
	if day < cooldown_until_day:
		return "Les investisseurs ne répondent plus avant le jour %d. Ils sont « en séminaire » (à la plage)." % (cooldown_until_day + 1)
	return ""


## Valorisation proposée, en centimes.
func valuation_cents(company: Company, round_def: FundingRound, investor: Investor, style: PitchStyle) -> int:
	var settings: FundingSettings = company.data.funding
	var by_revenue: float = company.investor_revenue_cents() * 365.0 * settings.revenue_multiple
	var hype_factor: float = 0.5 + hype / MAX_HYPE
	var reputation_factor: float = 0.8 + company.reputation.value() / 250.0
	var base: float = clampf(by_revenue, round_def.floor_cents, round_def.floor_cents * settings.max_premium)
	return roundi(base * hype_factor * reputation_factor
			* investor.valuation_multiplier * style.valuation_multiplier)


func raise_cents(company: Company, round_def: FundingRound, investor: Investor, style: PitchStyle) -> int:
	return roundi(valuation_cents(company, round_def, investor, style) * round_def.dilution)


func chance(company: Company, round_def: FundingRound, investor: Investor, style: PitchStyle) -> float:
	return clampf(round_def.base_chance + (hype - 50.0) / 200.0 + (company.reputation.value() - 50.0) / 300.0
			+ investor.chance_bonus + style.chance_bonus, MIN_CHANCE, MAX_CHANCE)


## Pitch devant `investor_id` avec le style `style_id`.
func pitch(company: Company, investor_id: StringName, style_id: StringName, day: int, tick: int) -> PitchOutcome:
	var settings: FundingSettings = company.data.funding
	var blocked: String = blocker(company, day)
	if not blocked.is_empty():
		return PitchOutcome.refused(blocked)
	var round_def: FundingRound = next_round(settings)
	var investor: Investor = settings.find_investor(investor_id)
	var style: PitchStyle = settings.find_style(style_id)
	if investor == null or not investor.rounds.has(round_def.id):
		return PitchOutcome.refused("Cet investisseur ne participe pas à cette levée.")
	if style == null:
		return PitchOutcome.refused("Style de pitch inconnu.")
	var outcome: PitchOutcome = PitchOutcome.new()
	var amount: int = raise_cents(company, round_def, investor, style)
	var valuation: int = valuation_cents(company, round_def, investor, style)
	outcome.success = rng.chance(chance(company, round_def, investor, style))
	if not outcome.success:
		cooldown_until_day = day + settings.failure_cooldown_days
		add_hype(style.hype_on_failure)
		outcome.text = Provider.pick_line(investor.failure_lines, rng)
		return outcome
	company.ledger.credit(amount, &"funding", "%s : %s" % [round_def.name, investor.name], tick)
	raised_total_cents += amount
	ownership *= 1.0 - round_def.dilution
	round_index += 1
	cooldown_until_day = day + settings.success_cooldown_days
	add_hype(style.hype_on_success)
	if round_def.ipo:
		is_public = true
		share_price = float(valuation) / settings.shares_outstanding
		share_history = [share_price]
	outcome.raised_cents = amount
	outcome.text = Provider.pick_line(investor.success_lines, rng)
	return outcome


func market_cap_cents(settings: FundingSettings) -> int:
	return roundi(share_price * settings.shares_outstanding)


## Valeur de vos parts en Bourse.
func stake_cents(settings: FundingSettings) -> int:
	return roundi(market_cap_cents(settings) * ownership)


## Fin de journée : la hype retombe doucement, et le cours bouge si on est en Bourse.
func end_day(settings: FundingSettings, reputation: float, hype_gain: float, report: DayReport) -> void:
	hype = clampf(hype * (1.0 - settings.hype_decay_per_day) + hype_gain, 0.0, MAX_HYPE)
	if not is_public:
		return
	var drift: float = (hype - 50.0) / 50.0 * 0.004 + (reputation - 50.0) / 50.0 * 0.002
	var change: float = clampf(rng.next_normal(drift, settings.share_volatility), -0.5, 0.5)
	share_price = maxf(1.0, share_price * (1.0 + change))
	share_history.append(share_price)
	if share_history.size() > HISTORY_DAYS:
		share_history = share_history.slice(share_history.size() - HISTORY_DAYS)
	if rng.chance(settings.share_line_chance):
		report.lines.append("Bourse · %s" % Provider.pick_line(settings.share_lines, rng) \
				.replace("{ticker}", settings.ticker).replace("{change}", "%+.1f %%" % (change * 100.0)))


func to_dict() -> Dictionary:
	return {"hype": hype, "round_index": round_index, "ownership": ownership, "raised_total_cents": raised_total_cents,
			"cooldown_until_day": cooldown_until_day, "is_public": is_public, "share_price": share_price,
			"share_history": share_history, "rng": rng.to_dict()}


func load_dict(data: Dictionary) -> void:
	hype = SaveRead.float_of(data, "hype", hype)
	round_index = maxi(0, SaveRead.int_of(data, "round_index"))
	ownership = SaveRead.float_of(data, "ownership", 1.0)
	raised_total_cents = SaveRead.int_of(data, "raised_total_cents")
	cooldown_until_day = SaveRead.int_of(data, "cooldown_until_day")
	is_public = SaveRead.bool_of(data, "is_public")
	share_price = SaveRead.float_of(data, "share_price")
	share_history.clear()
	var raw: Variant = data.get("share_history", [])
	if raw is Array:
		for value: Variant in raw as Array:
			if value is float or value is int:
				share_history.append(float(value))
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
