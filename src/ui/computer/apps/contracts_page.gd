class_name ContractsPage
extends OsAppPage
## Page Contrats : contrats en cours (avec la machine qui les sert) puis offres
## disponibles, évaluées sur la machine choisie pour les nouveaux contrats.

var _target_id: StringName = Company.HOME_DEPLOYMENT


func refresh() -> void:
	OsStyle.clear(self)
	var company: Company = _session.company
	var today: int = _session.time.clock.day()
	var active: Array[Contract] = company.active_contracts()
	var offers: Array[Contract] = company.offers()
	_target_id = MachinePicker.keep(company, _target_id)
	var tiles: Array[Control] = [
		OsStyle.stat_tile("en cours", str(active.size()), OsStyle.ACCENT),
		OsStyle.stat_tile("offres", str(offers.size())),
		OsStyle.stat_tile("revenu / jour", Money.format(company.daily_revenue_cents()), OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.CLIENT_HUB, "Des clients qui veulent tout, tout de suite, pour pas cher. Comme d'habitude.", tiles))
	if not _any_serving(company):
		add_child(_no_model_card())
	add_child(OsStyle.section("Contrats en cours · %d" % active.size()))
	if active.is_empty():
		add_child(OsStyle.label("Aucun contrat. Le garage est calme. Trop calme.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	for contract: Contract in active:
		_add_card(contract, company.predict(contract, contract.deployment_id), today)
		if company.deployments().size() > 1:
			add_child(_move_row(contract))

	add_child(OsStyle.section("Offres du jour · %d" % offers.size()))
	if company.deployments().size() > 1:
		add_child(_target_row())
	if offers.is_empty():
		add_child(OsStyle.label("Aucune offre. De nouveaux clients écrivent chaque matin.", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	for contract: Contract in offers:
		_add_card(contract, company.predict(contract, _target_id), today, company.would_break(contract, _target_id))


static func _any_serving(company: Company) -> bool:
	for deployment: Deployment in company.deployments():
		if deployment.is_serving():
			return true
	return false


## Premier jour : aucune machine ne fait tourner de modèle, donc aucun client
## ne peut être servi. On dit quoi faire et on ouvre GPU Manager d'un clic.
func _no_model_card() -> PanelContainer:
	var card: PanelContainer = OsStyle.accent_card(OsStyle.WARNING)
	card.name = "NoModel"
	var rows: VBoxContainer = OsStyle.column(6)
	card.add_child(rows)
	rows.add_child(OsStyle.label("D'abord, faites tourner un modèle", OsStyle.SIZE_BODY, OsStyle.WARNING))
	rows.add_child(OsStyle.label("Le PC du garage n'a encore aucun modèle lancé : aucun client ne peut être servi. Dans GPU Manager, choisissez un modèle et sa quantification, puis revenez ici : la prévision dira quels clients le PC peut tenir.",
			OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED, true))
	var footer: HBoxContainer = OsStyle.row(6)
	footer.add_child(OsStyle.spacer())
	var open: Button = OsStyle.button("Ouvrir GPU Manager", true)
	open.name = "OpenGpuManager"
	open.pressed.connect(func() -> void: app_requested.emit(OsApps.GPU_MANAGER))
	footer.add_child(open)
	rows.add_child(footer)
	return card


func _add_card(contract: Contract, prediction: SlaResult, today: int, breaks: Array[Contract] = []) -> void:
	var card: ContractCard = ContractCard.build(contract, prediction, _session.data, today, breaks)
	card.accept_pressed.connect(_on_accept)
	card.cancel_pressed.connect(_on_cancel)
	add_child(card)


## Choix de la machine sur laquelle signer les nouveaux contrats.
func _target_row() -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(OsStyle.label("Signer sur", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	var picker: OptionButton = MachinePicker.build(_session.company, _target_id)
	picker.name = "TargetPicker"
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(func(_index: int) -> void:
		_target_id = MachinePicker.selected_id(picker)
		refresh.call_deferred())
	line.add_child(picker)
	return line


func _move_row(contract: Contract) -> HBoxContainer:
	var line: HBoxContainer = OsStyle.row()
	line.add_child(OsStyle.label("Tourne sur", OsStyle.SIZE_SMALL, OsStyle.TEXT_FAINT))
	var picker: OptionButton = MachinePicker.build(_session.company, contract.deployment_id)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.item_selected.connect(func(_index: int) -> void:
		var error: String = _session.move_contract(contract.id, MachinePicker.selected_id(picker))
		message.emit(error if not error.is_empty() else "%s déménage. Le client n'a rien remarqué." % contract.client_name,
				not error.is_empty()))
	line.add_child(picker)
	return line


func _on_accept(contract_id: int) -> void:
	var error: String = _session.accept(contract_id, _target_id)
	message.emit(error if not error.is_empty() else "Contrat signé. Le client compte sur vous.", not error.is_empty())


func _on_cancel(contract_id: int) -> void:
	var error: String = _session.cancel(contract_id)
	message.emit(error if not error.is_empty() else "Contrat résilié. Le client vous le fera payer.", not error.is_empty())
