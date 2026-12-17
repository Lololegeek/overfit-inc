class_name Acquisitions
extends RefCounted
## Offres de rachat : à partir d'un certain palier, un géant de l'IA écrit
## parfois pour racheter Overfit Inc. Accepter met fin à l'aventure avec un
## gros chèque (votre part, après dilution) ; refuser donne de la hype.
## Une seule offre à la fois, qui expire si on ne répond pas.

const RNG_SALT: int = 0xAC0B
const ACCEPT: StringName = &"accept"
const REFUSE: StringName = &"refuse"
const NONE: int = -1
## Jours restants quand le bilan du jour rappelle une offre sans réponse.
const REMINDER_DAYS_LEFT: int = 2

var rng: RngService
var last_offer_day: int = -100000
var pending_mail_id: int = NONE
var pending_buyer: StringName = &""
var pending_day: int = NONE
## Prix pour 100 % de l'entreprise, et la part qui revient au fondateur.
var pending_price_cents: int = 0
var pending_share_cents: int = 0
var refused: int = 0
var last_refuse_day: int = NONE
var sold: bool = false
var sold_to: StringName = &""
var sold_day: int = NONE
var sold_share_cents: int = 0


static func create(seed_value: int) -> Acquisitions:
	var acquisitions: Acquisitions = Acquisitions.new()
	acquisitions.rng = RngService.new(seed_value ^ RNG_SALT)
	return acquisitions


## Prix de base d'un rachat (100 % des parts), avant le coefficient de l'acheteur.
static func price_cents(settings: AcquisitionSettings, company: Company) -> int:
	var by_revenue: float = company.daily_revenue_cents() * 365.0 * settings.revenue_multiple
	return maxi(settings.floor_cents(company.tier.index), roundi(by_revenue))


func has_pending() -> bool:
	return pending_mail_id != NONE


## Fin de journée : fait expirer la vieille offre, puis en envoie peut-être une
## nouvelle. Renvoie le mail envoyé, ou null.
func end_day(settings: AcquisitionSettings, company: Company, day: int, report: DayReport) -> MailMessage:
	if sold:
		return null
	if has_pending() and day - pending_day >= settings.expiry_days:
		var old: MailMessage = company.mailbox.find(pending_mail_id)
		if old != null and old.awaits_answer():
			old.answer = settings.expired_text
		_clear_pending()
	elif has_pending() and day - pending_day == settings.expiry_days - REMINDER_DAYS_LEFT:
		var buyer: AcquisitionBuyer = settings.find_buyer(pending_buyer)
		report.lines.append("Rappel : l'offre de rachat de %s (votre part : %s) expire dans %d jours. Réponse dans Mail." % [
				buyer.name if buyer != null else "l'acheteur", Money.format(pending_share_cents), REMINDER_DAYS_LEFT])
	if has_pending() or company.sandbox or company.funding.is_public or company.goals.won:
		return null
	if company.tier.index < settings.min_tier or day - last_offer_day < settings.cooldown_days:
		return null
	if settings.buyers.is_empty() or not rng.chance(settings.chance_per_day):
		return null
	return send_offer(settings, company, settings.buyers[rng.next_int_range(0, settings.buyers.size() - 1)], day, report)


## Envoie l'offre de `buyer` (sans tirage au sort).
func send_offer(settings: AcquisitionSettings, company: Company, buyer: AcquisitionBuyer, day: int, report: DayReport) -> MailMessage:
	var price: int = roundi(price_cents(settings, company) * buyer.price_multiplier)
	var share: int = roundi(price * company.funding.ownership)
	var body: String = buyer.body.replace("{price}", Money.format(price)).replace("{share}", Money.format(share))
	var mail: MailMessage = MailMessage.new(buyer.from_name, buyer.from_address, buyer.subject, body, day)
	mail.choices.append(MailChoice.new(ACCEPT, buyer.accept_label))
	mail.choices.append(MailChoice.new(REFUSE, buyer.refuse_label))
	mail.acquisition_buyer = buyer.id
	company.mailbox.add(mail)
	pending_mail_id = mail.id
	pending_buyer = buyer.id
	pending_day = day
	pending_price_cents = price
	pending_share_cents = share
	last_offer_day = day
	report.lines.append("Mail · %s veut racheter Overfit Inc. Réponse attendue sous %d jours." % [buyer.name, settings.expiry_days])
	return mail


## Répond à l'offre. Renvoie une erreur lisible, ou "".
func answer(settings: AcquisitionSettings, company: Company, mail: MailMessage, choice_id: StringName, day: int, tick: int) -> String:
	if mail.id != pending_mail_id or not mail.awaits_answer():
		return "Cette offre n'est plus sur la table. Les géants de l'IA ont la mémoire courte."
	var buyer: AcquisitionBuyer = settings.find_buyer(pending_buyer)
	var choice: MailChoice = mail.find_choice(choice_id)
	if buyer == null or choice == null:
		return "Réponse inconnue."
	if choice_id == ACCEPT:
		if pending_share_cents > 0:
			company.ledger.credit(pending_share_cents, &"exit", "Rachat par %s" % buyer.name, tick)
		sold = true
		sold_to = buyer.id
		sold_day = day
		sold_share_cents = pending_share_cents
		mail.answer = "Votre réponse : %s\n\n%s" % [choice.label, buyer.accept_reply]
	else:
		refused += 1
		last_refuse_day = day
		company.funding.add_hype(settings.refuse_hype)
		company.reputation.change(settings.refuse_reputation)
		mail.answer = "Votre réponse : %s\n\n%s" % [choice.label, buyer.refuse_reply]
	mail.read = true
	_clear_pending()
	return ""


func _clear_pending() -> void:
	pending_mail_id = NONE
	pending_buyer = &""
	pending_day = NONE
	pending_price_cents = 0
	pending_share_cents = 0


func to_dict() -> Dictionary:
	return {"rng": rng.to_dict(), "last_offer_day": last_offer_day, "pending_mail_id": pending_mail_id,
			"pending_buyer": String(pending_buyer), "pending_day": pending_day,
			"pending_price_cents": pending_price_cents, "pending_share_cents": pending_share_cents,
			"refused": refused, "last_refuse_day": last_refuse_day, "sold": sold, "sold_to": String(sold_to), "sold_day": sold_day,
			"sold_share_cents": sold_share_cents}


func load_dict(data: Dictionary) -> void:
	rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	last_offer_day = SaveRead.int_of(data, "last_offer_day", -100000)
	pending_mail_id = SaveRead.int_of(data, "pending_mail_id", NONE)
	pending_buyer = SaveRead.id(data, "pending_buyer")
	pending_day = SaveRead.int_of(data, "pending_day", NONE)
	pending_price_cents = SaveRead.int_of(data, "pending_price_cents")
	pending_share_cents = SaveRead.int_of(data, "pending_share_cents")
	refused = SaveRead.int_of(data, "refused")
	last_refuse_day = SaveRead.int_of(data, "last_refuse_day", NONE)
	sold = SaveRead.bool_of(data, "sold")
	sold_to = SaveRead.id(data, "sold_to")
	sold_day = SaveRead.int_of(data, "sold_day", NONE)
	sold_share_cents = SaveRead.int_of(data, "sold_share_cents")
