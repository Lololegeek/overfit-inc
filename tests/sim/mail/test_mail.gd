extends GutTest
## Boîte mail : offres des clients, mails du support et du comptable.

var _data: GameData
var _company: Company


func before_all() -> void:
	_data = GameData.load_all()


func before_each() -> void:
	_company = Company.create(_data, 808)


func test_every_client_has_a_mail_style() -> void:
	assert_eq(_data.mail.size(), _data.clients.size())


func test_starts_with_a_welcome_mail() -> void:
	assert_eq(_company.mailbox.size(), 1)
	assert_eq(_company.mailbox.unread_count(), 1)


func test_each_offer_arrives_by_mail_in_the_client_style() -> void:
	var created: int = _company.open_first_day(0)
	assert_gt(created, 0)
	var offers: int = 0
	for mail: MailMessage in _company.mailbox.messages():
		if not mail.is_offer():
			continue
		offers += 1
		var contract: Contract = _company.find_contract(mail.contract_id)
		assert_not_null(contract)
		assert_eq(mail.from_name, contract.client_name)
		assert_string_contains(mail.body, contract.request_text)
		assert_string_contains(mail.body, Money.format(contract.daily_pay_cents))
		assert_string_contains(mail.from_address, "@" + _data.mail.find(contract.client_id).from_domain)
		assert_false(mail.body.contains("{request}"))
	assert_eq(offers, created)


func test_alibubba_support_writes_after_an_outage() -> void:
	_company.ledger.credit(1_000_000_00, &"test", "Mécène", 0)
	_company.rent_server(&"alibubba_discovery", 0, 0)
	var outages: int = 0
	for day: int in 200:
		outages = _company.end_day(day, (day + 1) * 1440).outages
		if outages > 0:
			break
	assert_gt(outages, 0, "Alibubba finit toujours par tomber.")
	var support_mails: int = 0
	for mail: MailMessage in _company.mailbox.messages():
		if mail.from_name.begins_with("Support Alibubba"):
			support_mails += 1
			assert_string_contains(mail.body, "Alibubba n°1")
	assert_gt(support_mails, 0)


func test_reaching_a_tier_brings_a_letter_from_the_accountant() -> void:
	_company.ledger.credit(_data.tiers.at(1).min_cash_cents, &"test", "Gros contrat", 0)
	_company.end_day(0, 1440)
	var found: bool = false
	for mail: MailMessage in _company.mailbox.messages():
		found = found or mail.subject.contains(_data.tiers.at(1).name)
	assert_true(found)


func test_mark_read_and_overflow() -> void:
	var box: Mailbox = Mailbox.new()
	for i: int in Mailbox.MAX_MESSAGES + 5:
		box.add(MailMessage.new("A", "a@b.c", "Objet %d" % i, "Corps", 0))
	assert_eq(box.size(), Mailbox.MAX_MESSAGES)
	assert_eq(box.messages()[0].subject, "Objet %d" % (Mailbox.MAX_MESSAGES + 4), "Le plus récent en premier.")
	box.mark_read(box.messages()[0].id)
	assert_eq(box.unread_count(), Mailbox.MAX_MESSAGES - 1)
	box.mark_all_read()
	assert_eq(box.unread_count(), 0)


func test_slug_makes_plausible_addresses() -> void:
	assert_eq(MailWriter._slug("Léa (thèse en 7e année)"), "lea.these.en.7e.annee")
	assert_eq(MailWriter._slug("???"), "contact")
