class_name Mailbox
extends RefCounted
## Boîte de réception : les mails du plus récent au plus ancien. Les plus
## vieux partent à la corbeille quand elle déborde.

const MAX_MESSAGES: int = 80

var _messages: Array[MailMessage] = []
var _next_id: int = 1


func messages() -> Array[MailMessage]:
	return _messages.duplicate()


func add(message: MailMessage) -> MailMessage:
	message.id = _next_id
	_next_id += 1
	_messages.push_front(message)
	if _messages.size() > MAX_MESSAGES:
		_messages.resize(MAX_MESSAGES)
	return message


func find(id: int) -> MailMessage:
	for message: MailMessage in _messages:
		if message.id == id:
			return message
	return null


func unread_count() -> int:
	var count: int = 0
	for message: MailMessage in _messages:
		if not message.read:
			count += 1
	return count


func mark_read(id: int) -> void:
	var message: MailMessage = find(id)
	if message != null:
		message.read = true


func mark_all_read() -> void:
	for message: MailMessage in _messages:
		message.read = true


func size() -> int:
	return _messages.size()
