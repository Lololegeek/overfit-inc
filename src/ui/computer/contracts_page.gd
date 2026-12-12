class_name ContractsPage
extends VBoxContainer
## Page Contrats : contrats en cours puis offres disponibles.

signal message(text: String, is_error: bool)

var _session: GameSession


func bind(session: GameSession) -> void:
	_session = session
	add_theme_constant_override("separation", 10)


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var today: int = _session.time.clock.day()
	var active: Array[Contract] = company.active_contracts()
	var offers: Array[Contract] = company.offers()

	add_child(OsStyle.label("En cours (%d)" % active.size(), OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED))
	if active.is_empty():
		add_child(OsStyle.label("Aucun contrat. Le garage est calme. Trop calme.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	for contract: Contract in active:
		_add_card(contract, company.predict(contract, contract.deployment_id), today)

	add_child(OsStyle.label("Offres (%d)" % offers.size(), OsStyle.SIZE_BODY, OsStyle.TEXT_MUTED))
	if offers.is_empty():
		add_child(OsStyle.label("Aucune offre. De nouveaux clients écrivent chaque matin.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	for contract: Contract in offers:
		_add_card(contract, company.predict(contract, Company.HOME_DEPLOYMENT), today)


func _add_card(contract: Contract, prediction: SlaResult, today: int) -> void:
	var card: ContractCard = ContractCard.build(contract, prediction, _session.data, today)
	card.accept_pressed.connect(_on_accept)
	card.cancel_pressed.connect(_on_cancel)
	add_child(card)


func _on_accept(contract_id: int) -> void:
	var error: String = _session.accept(contract_id, Company.HOME_DEPLOYMENT)
	message.emit(error if not error.is_empty() else "Contrat signé. Le client compte sur vous.", not error.is_empty())


func _on_cancel(contract_id: int) -> void:
	var error: String = _session.cancel(contract_id)
	message.emit(error if not error.is_empty() else "Contrat résilié. Le client vous le fera payer.", not error.is_empty())
