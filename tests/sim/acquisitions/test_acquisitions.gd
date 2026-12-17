extends GutTest
## Offres de rachat : quand elles arrivent, accepter (fin « Vendu ! »),
## refuser (hype), expiration et sauvegarde.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 9)
	_company.goals.enabled = false
	_company.tier.index = _data.acquisitions.min_tier


func _settings(chance: float) -> AcquisitionSettings:
	var settings: AcquisitionSettings = AcquisitionSettings.from_dict({}, "test", DataReader.new())
	settings.min_tier = _data.acquisitions.min_tier
	settings.chance_per_day = chance
	settings.cooldown_days = _data.acquisitions.cooldown_days
	settings.expiry_days = _data.acquisitions.expiry_days
	settings.floor_cents_by_tier = _data.acquisitions.floor_cents_by_tier
	settings.revenue_multiple = _data.acquisitions.revenue_multiple
	settings.refuse_hype = _data.acquisitions.refuse_hype
	settings.refuse_reputation = _data.acquisitions.refuse_reputation
	settings.expired_text = _data.acquisitions.expired_text
	settings.buyers = _data.acquisitions.buyers
	return settings


func _offer(day: int = 100) -> MailMessage:
	return _company.acquisitions.send_offer(_data.acquisitions, _company, _data.acquisitions.buyers[0], day, DayReport.new())


func test_data_loads_the_buyers() -> void:
	assert_true(_data.is_valid(), str(_data.errors()))
	assert_gte(_data.acquisitions.buyers.size(), 3)
	for buyer: AcquisitionBuyer in _data.acquisitions.buyers:
		assert_true(buyer.body.contains("{price}") and buyer.body.contains("{share}"), "%s donne le prix et la part." % buyer.id)
	for index: int in range(1, _data.acquisitions.floor_cents_by_tier.size()):
		assert_gt(_data.acquisitions.floor_cents_by_tier[index], _data.acquisitions.floor_cents_by_tier[index - 1])


func test_no_offer_below_the_minimum_tier_or_in_sandbox() -> void:
	var always: AcquisitionSettings = _settings(1.0)
	_company.tier.index = always.min_tier - 1
	assert_null(_company.acquisitions.end_day(always, _company, 100, DayReport.new()), "Trop petit pour intéresser.")
	_company.tier.index = always.min_tier
	_company.sandbox = true
	assert_null(_company.acquisitions.end_day(always, _company, 100, DayReport.new()), "Pas d'offre en Sandbox.")
	_company.sandbox = false
	_company.funding.is_public = true
	assert_null(_company.acquisitions.end_day(always, _company, 100, DayReport.new()), "Une boîte cotée ne reçoit pas de mail de rachat.")


func test_an_offer_arrives_with_its_price_and_waits_for_an_answer() -> void:
	var always: AcquisitionSettings = _settings(1.0)
	var report: DayReport = DayReport.new()
	var mail: MailMessage = _company.acquisitions.end_day(always, _company, 100, report)
	assert_not_null(mail)
	assert_true(mail.awaits_answer())
	assert_false(mail.acquisition_buyer.is_empty())
	assert_not_null(_company.mailbox.find(mail.id))
	assert_false(mail.body.contains("{price}"), "Les montants sont remplis.")
	assert_gte(_company.acquisitions.pending_price_cents, roundi(always.floor_cents(_company.tier.index) * 0.5))
	assert_eq(report.lines.size(), 1)
	assert_null(_company.acquisitions.end_day(always, _company, 101, DayReport.new()), "Une seule offre à la fois.")


func test_accepting_sells_the_company_and_pays_the_founder_share() -> void:
	_company.funding.ownership = 0.5
	var mail: MailMessage = _offer()
	var share: int = _company.acquisitions.pending_share_cents
	assert_eq(share, roundi(_company.acquisitions.pending_price_cents * 0.5), "Le fondateur touche sa part, pas tout.")
	var before: int = _company.ledger.balance_cents()
	assert_eq(_company.answer_mail(mail.id, Acquisitions.ACCEPT, 101, 0), "")
	assert_eq(_company.ledger.balance_cents() - before, share)
	assert_true(_company.acquisitions.sold)
	assert_eq(_company.acquisitions.sold_to, _data.acquisitions.buyers[0].id)
	assert_false(mail.awaits_answer())
	assert_null(_company.acquisitions.end_day(_settings(1.0), _company, 200, DayReport.new()), "Plus d'offre une fois vendue.")
	assert_eq(_data.careers.title_for(_company).id, &"golden_exit", "La carrière se termine en exit doré.")


func test_refusing_gives_hype_and_counts_for_the_trophy() -> void:
	var hype: float = _company.funding.hype
	var mail: MailMessage = _offer()
	assert_eq(_company.answer_mail(mail.id, Acquisitions.REFUSE, 101, 0), "")
	assert_false(_company.acquisitions.sold)
	assert_eq(_company.acquisitions.refused, 1)
	assert_eq(_company.acquisitions.last_refuse_day, 101, "Pioupiou commente le refus le soir même.")
	assert_gt(_company.funding.hype, hype)
	assert_ne(_company.answer_mail(mail.id, Acquisitions.ACCEPT, 102, 0), "", "On ne peut pas revenir sur un refus.")


func test_an_unanswered_offer_expires() -> void:
	var mail: MailMessage = _offer(100)
	_company.acquisitions.end_day(_settings(0.0), _company, 100 + _data.acquisitions.expiry_days, DayReport.new())
	assert_false(_company.acquisitions.has_pending())
	assert_eq(mail.answer, _data.acquisitions.expired_text)
	assert_ne(_company.answer_mail(mail.id, Acquisitions.ACCEPT, 120, 0), "")


func test_a_pending_offer_survives_a_save() -> void:
	var mail: MailMessage = _offer()
	var restored: Company = CompanyCodec.decode(CompanyCodec.encode(_company), _data)
	assert_eq(restored.acquisitions.pending_mail_id, mail.id)
	assert_eq(restored.mailbox.find(mail.id).acquisition_buyer, mail.acquisition_buyer)
	assert_eq(restored.answer_mail(mail.id, Acquisitions.ACCEPT, 101, 0), "")
	assert_true(restored.acquisitions.sold)


func test_the_day_report_reminds_an_offer_before_it_expires() -> void:
	_offer(100)
	var report: DayReport = DayReport.new()
	_company.acquisitions.end_day(_settings(0.0), _company, 100 + _data.acquisitions.expiry_days - Acquisitions.REMINDER_DAYS_LEFT, report)
	assert_eq(report.lines.size(), 1)
	assert_true(report.lines[0].begins_with("Rappel"))
	assert_true(_company.acquisitions.has_pending(), "Un rappel n'annule pas l'offre.")
