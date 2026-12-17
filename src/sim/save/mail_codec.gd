class_name MailCodec
extends RefCounted
## Boîte mail ⇄ dictionnaire de sauvegarde.


static func encode(mailbox: Mailbox) -> Dictionary:
	var messages: Array[Dictionary] = []
	for mail: MailMessage in mailbox.messages():
		var entry: Dictionary = {"id": mail.id, "day": mail.day, "from_name": mail.from_name, "from_address": mail.from_address,
				"subject": mail.subject, "body": mail.body, "contract_id": mail.contract_id, "read": mail.read}
		if not mail.choices.is_empty():
			var choices: Array[Dictionary] = []
			for choice: MailChoice in mail.choices:
				choices.append({"id": String(choice.id), "label": choice.label})
			entry["choices"] = choices
			entry["saga_chapter"] = String(mail.saga_chapter)
			entry["acquisition_buyer"] = String(mail.acquisition_buyer)
			entry["answer"] = mail.answer
		messages.append(entry)
	return {"next_id": mailbox._next_id, "messages": messages}


static func decode(data: Dictionary) -> Mailbox:
	var mailbox: Mailbox = Mailbox.new()
	for raw: Dictionary in SaveRead.dicts(data, "messages"):
		var mail: MailMessage = MailMessage.new(SaveRead.text(raw, "from_name"), SaveRead.text(raw, "from_address"),
				SaveRead.text(raw, "subject"), SaveRead.text(raw, "body"), SaveRead.int_of(raw, "day"))
		mail.id = SaveRead.int_of(raw, "id")
		mail.contract_id = SaveRead.int_of(raw, "contract_id", MailMessage.NO_CONTRACT)
		mail.read = SaveRead.bool_of(raw, "read")
		for choice: Dictionary in SaveRead.dicts(raw, "choices"):
			mail.choices.append(MailChoice.new(SaveRead.id(choice, "id"), SaveRead.text(choice, "label")))
		mail.saga_chapter = SaveRead.id(raw, "saga_chapter")
		mail.acquisition_buyer = SaveRead.id(raw, "acquisition_buyer")
		mail.answer = SaveRead.text(raw, "answer")
		mailbox._messages.append(mail)
	mailbox._next_id = maxi(SaveRead.int_of(data, "next_id", 1), mailbox._messages.size() + 1)
	return mailbox
