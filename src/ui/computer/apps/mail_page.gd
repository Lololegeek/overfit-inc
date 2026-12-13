class_name MailPage
extends OsAppPage
## Page Mail : la liste des mails à gauche, le mail ouvert à droite. Un mail
## d'offre se signe directement, sur la machine choisie.

const LIST_WIDTH: float = 330.0

var _selected_id: int = 0
var _target_id: StringName = Company.HOME_DEPLOYMENT


func refresh() -> void:
	OsStyle.clear(self)
	var mailbox: Mailbox = _session.company.mailbox
	var messages: Array[MailMessage] = mailbox.messages()
	var waiting: int = messages.filter(func(mail: MailMessage) -> bool: return mail.awaits_answer()).size()
	var tiles: Array[Control] = [
		OsStyle.stat_tile("non lus", str(mailbox.unread_count()), OsStyle.ACCENT),
		OsStyle.stat_tile("à répondre", str(waiting), OsStyle.WARNING),
	]
	add_child(OsStyle.app_hero(OsApps.MAIL, "Clients, hébergeurs, comptable et Jean-Michel. Surtout Jean-Michel.", tiles))
	var header: HBoxContainer = OsStyle.row()
	header.add_child(OsStyle.label("Boîte de réception · %d non lu%s" % [mailbox.unread_count(),
			"s" if mailbox.unread_count() > 1 else ""], OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED))
	header.add_child(OsStyle.spacer())
	var all_read: Button = OsStyle.button("Tout marquer comme lu")
	all_read.name = "ReadAll"
	all_read.disabled = mailbox.unread_count() == 0
	all_read.pressed.connect(func() -> void: _session.read_all_mail())
	header.add_child(all_read)
	add_child(header)
	var split: HBoxContainer = OsStyle.row(12)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	var list: VBoxContainer = OsStyle.column(4)
	list.custom_minimum_size = Vector2(LIST_WIDTH, 0)
	split.add_child(list)
	for mail: MailMessage in messages:
		list.add_child(_list_item(mail))
	var selected: MailMessage = mailbox.find(_selected_id)
	if selected == null and not messages.is_empty():
		selected = messages[0]
		_selected_id = selected.id
	if selected != null:
		split.add_child(_reader(selected))


## Ouvre un mail et le marque comme lu.
func open_mail(message_id: int) -> void:
	_selected_id = message_id
	_session.read_mail.call_deferred(message_id)


func selected_id() -> int:
	return _selected_id


func _list_item(mail: MailMessage) -> Button:
	var item: Button = OsStyle.button("%s%s\n%s · jour %d" % [("● " if not mail.read else "") + ("↩ " if mail.awaits_answer() else ""), mail.subject,
			mail.from_name, mail.day + 1], mail.id == _selected_id)
	item.name = "Mail_%d" % mail.id
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.clip_text = true
	item.custom_minimum_size = Vector2(LIST_WIDTH, 48)
	item.pressed.connect(func() -> void: open_mail(mail.id))
	return item


func _reader(mail: MailMessage) -> PanelContainer:
	var card: PanelContainer = OsStyle.card()
	card.name = "Reader"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	rows.add_child(OsStyle.label(mail.subject, OsStyle.SIZE_TITLE, OsStyle.TEXT, true))
	rows.add_child(OsStyle.label("De : %s <%s> · jour %d" % [mail.from_name, mail.from_address, mail.day + 1],
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var body: Label = OsStyle.label(mail.body, OsStyle.SIZE_BODY, OsStyle.TEXT, true)
	body.name = "Body"
	rows.add_child(body)
	if mail.is_offer():
		rows.add_child(_offer_actions(mail))
	if not mail.answer.is_empty():
		var answer: Label = OsStyle.label(mail.answer, OsStyle.SIZE_BODY, OsStyle.ACCENT, true)
		answer.name = "Answer"
		rows.add_child(answer)
	elif mail.awaits_answer():
		rows.add_child(_choice_buttons(mail))
	return card


func _choice_buttons(mail: MailMessage) -> Control:
	var column: VBoxContainer = OsStyle.column(6)
	column.add_child(OsStyle.label("Votre réponse :", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	for choice: MailChoice in mail.choices:
		var button: Button = OsStyle.button(choice.label, choice == mail.choices[0])
		button.name = "Choice_%s" % choice.id
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func() -> void:
			var error: String = _session.answer_mail(mail.id, choice.id)
			if not error.is_empty():
				message.emit(error, true))
		column.add_child(button)
	return column


func _offer_actions(mail: MailMessage) -> Control:
	var contract: Contract = _session.company.find_contract(mail.contract_id)
	if contract == null or contract.status != Contract.Status.OFFERED:
		return OsStyle.label("Cette offre n'est plus disponible (signée, expirée ou partie chez un concurrent).",
				OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT, true)
	var row: HBoxContainer = OsStyle.row()
	_target_id = MachinePicker.keep(_session.company, _target_id)
	if _session.company.deployments().size() > 1:
		row.add_child(OsStyle.label("Signer sur", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
		var picker: OptionButton = MachinePicker.build(_session.company, _target_id)
		picker.item_selected.connect(func(_index: int) -> void:
			_target_id = MachinePicker.selected_id(picker)
			refresh.call_deferred())
		row.add_child(picker)
	var verdict: SlaResult = _session.company.predict(contract, _target_id)
	var breaks: int = _session.company.would_break(contract, _target_id).size()
	var forecast: String = "SLA tenu" if verdict.ok else "SLA raté"
	if breaks > 0:
		forecast += ", mais %d contrat(s) en cours lâcheraient" % breaks
	row.add_child(OsStyle.label("Prévision : %s" % forecast, OsStyle.SIZE_SMALL,
			OsStyle.SUCCESS if verdict.ok and breaks == 0 else OsStyle.WARNING))
	row.add_child(OsStyle.spacer())
	var accept: Button = OsStyle.button("Accepter l'offre", true)
	accept.name = "AcceptFromMail"
	accept.pressed.connect(func() -> void:
		var error: String = _session.accept(contract.id, _target_id)
		message.emit(error if not error.is_empty() else "Contrat signé avec %s." % contract.client_name, not error.is_empty()))
	row.add_child(accept)
	return row
