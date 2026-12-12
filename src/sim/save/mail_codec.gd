class_name MailCodec
extends RefCounted
## Boîte mail ⇄ dictionnaire de sauvegarde.


static func encode(mailbox: Mailbox) -> Dictionary:
	var messages: Array[Dictionary] = []
	for mail: MailMessage in mailbox.messages():
		messages.append({"id": mail.id, "day": mail.day, "from_name": mail.from_name, "from_address": mail.from_address,
				"subject": mail.subject, "body": mail.body, "contract_id": mail.contract_id, "read": mail.read})
	return {"next_id": mailbox._next_id, "messages": messages}


static func decode(data: Dictionary) -> Mailbox:
	var mailbox: Mailbox = Mailbox.new()
	for raw: Dictionary in SaveRead.dicts(data, "messages"):
		var mail: MailMessage = MailMessage.new(SaveRead.text(raw, "from_name"), SaveRead.text(raw, "from_address"),
				SaveRead.text(raw, "subject"), SaveRead.text(raw, "body"), SaveRead.int_of(raw, "day"))
		mail.id = SaveRead.int_of(raw, "id")
		mail.contract_id = SaveRead.int_of(raw, "contract_id", MailMessage.NO_CONTRACT)
		mail.read = SaveRead.bool_of(raw, "read")
		mailbox._messages.append(mail)
	mailbox._next_id = maxi(SaveRead.int_of(data, "next_id", 1), mailbox._messages.size() + 1)
	return mailbox
