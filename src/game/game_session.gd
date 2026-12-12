class_name GameSession
extends Node
## Partie en cours : relie l'entreprise simulée (Company) à l'horloge de jeu.
##
## Chaque nouveau jour clôt le précédent (contrats, charges, offres) et publie
## son bilan. Les écrans passent par ici pour agir, puis écoutent `changed`.

signal changed
signal day_closed(report: DayReport)
## L'entreprise vient de faire faillite : la partie est finie.
signal bankrupted(report: DayReport)

@export var time: GameTime

var data: GameData
var company: Company
var last_report: DayReport = null


func _ready() -> void:
	assert(time != null, "GameSession a besoin de GameTime.")
	data = GameData.load_all()
	if not data.is_valid():
		push_error("Données invalides : la gestion est désactivée.")
		return
	company = Company.create(data, randi())
	company.open_first_day(time.clock.day())
	EventBus.day_started.connect(_on_day_started)


func is_ready() -> bool:
	return company != null


func accept(contract_id: int, deployment_id: StringName) -> String:
	return _notify(company.accept(contract_id, deployment_id))


func cancel(contract_id: int) -> String:
	return _notify(company.cancel(contract_id, time.clock.tick()))


func deploy(deployment_id: StringName, model_id: StringName, quant_id: StringName) -> String:
	return _notify(company.deploy(deployment_id, model_id, quant_id))


func rent_server(offer_id: StringName) -> String:
	return _notify(company.rent_server(offer_id, time.clock.day(), time.clock.tick()))


func release_server(deployment_id: StringName) -> String:
	return _notify(company.release_server(deployment_id))


func move_contract(contract_id: int, deployment_id: StringName) -> String:
	return _notify(company.move_contract(contract_id, deployment_id))


func take_loan(offer_id: StringName) -> String:
	return _notify(company.take_loan(offer_id, time.clock.tick()))


func read_mail(message_id: int) -> void:
	company.mailbox.mark_read(message_id)
	changed.emit()


func read_all_mail() -> void:
	company.mailbox.mark_all_read()
	changed.emit()


func _notify(error: String) -> String:
	if error.is_empty():
		changed.emit()
	return error


func _on_day_started(day: int) -> void:
	last_report = company.end_day(day - 1, time.clock.tick())
	day_closed.emit(last_report)
	changed.emit()
	if last_report.bankrupt:
		bankrupted.emit(last_report)
