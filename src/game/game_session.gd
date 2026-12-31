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
## Une sauvegarde vient d'être chargée.
signal loaded
## Un objectif de la campagne vient d'être atteint.
signal goal_completed(goal: GoalDef)
## Le dernier objectif est atteint : le joueur a fini le jeu.
signal won(goal: GoalDef)
## Overfit Inc. vient d'être rachetée : la partie se termine par une vente.
signal sold
## Un trophée vient d'être débloqué.
signal achievement_unlocked(achievement: AchievementDef)

@export var time: GameTime

var data: GameData
var company: Company
var last_report: DayReport = null
var slots: SaveSlots = SaveSlots.new()
## Emplacement de la sauvegarde automatique (0 = aucun).
var active_slot: int = 0
## Fournit la place dans le monde 3D à sauvegarder (renvoie un Dictionary).
var world_provider: Callable = Callable()
## Place dans le monde relue avec la dernière partie chargée.
var loaded_world: Dictionary = {}


func _ready() -> void:
	assert(time != null, "GameSession a besoin de GameTime.")
	# Données déjà lues par l'écran de démarrage, sinon on les lit ici.
	data = BootHandoff.take_data()
	if data == null:
		data = GameData.load_all()
	if not data.is_valid():
		push_error("Données invalides : la gestion est désactivée.")
		return
	company = Company.create(data, randi())
	company.open_first_day(time.clock.day())
	active_slot = slots.first_empty()
	EventBus.day_started.connect(_on_day_started)


## Repart d'une entreprise neuve en mode Sandbox (argent illimité, sans campagne).
func start_sandbox() -> void:
	company = Company.create(data, randi())
	company.enable_sandbox(time.clock.tick())
	company.open_first_day(time.clock.day())
	last_report = null
	changed.emit()


func is_ready() -> bool:
	return company != null


func accept(contract_id: int, deployment_id: StringName) -> String:
	return _notify(company.accept(contract_id, deployment_id))


func cancel(contract_id: int) -> String:
	return _notify(company.cancel(contract_id, time.clock.tick()))


func deploy(deployment_id: StringName, model_id: StringName, quant_id: StringName) -> String:
	return _notify(company.deploy(deployment_id, model_id, quant_id))


func deploy_site(site_id: StringName, model_id: StringName, quant_id: StringName) -> SiteDeploy:
	var result: SiteDeploy = company.deploy_site(site_id, model_id, quant_id)
	_notify(result.error)
	return result


func rent_server(offer_id: StringName) -> String:
	return _notify(company.rent_server(offer_id, time.clock.day(), time.clock.tick()))


func release_server(deployment_id: StringName) -> String:
	return _notify(company.release_server(deployment_id))


func buy_site(site_id: StringName) -> String:
	return _notify(company.buy_site(site_id, time.clock.tick()))


func order_machine(site_id: StringName, gpu_id: StringName, count: int, form: StringName, picks: Dictionary[StringName, StringName]) -> String:
	return _notify(WorkshopDesk.order_machine(company, site_id, gpu_id, count, form, picks, time.clock.day(), time.clock.tick()))


func order_prototype(line_id: int, picks: Dictionary[StringName, StringName]) -> String:
	return _notify(WorkshopDesk.order_prototype(company, line_id, picks, time.clock.tick()))


func deliver_order(order_id: int) -> String:
	return _notify(WorkshopDesk.deliver(company, order_id))


func cancel_order(order_id: int) -> String:
	return _notify(WorkshopDesk.cancel(company, order_id, time.clock.tick()))


func bring_order(order_id: int) -> void:
	company.workshop.bring(order_id)
	_notify("")


func delegate_server(site_id: StringName, gpu_id: StringName, count: int) -> String:
	return _notify(WorkshopDesk.delegate(company, site_id, gpu_id, count, time.clock.day(), time.clock.tick()))


func sell_server(deployment_id: StringName) -> String:
	return _notify(company.sell_server(deployment_id, time.clock.tick()))


func answer_mail(mail_id: int, choice_id: StringName) -> String:
	var was_sold: bool = company.acquisitions.sold
	var error: String = _notify(company.answer_mail(mail_id, choice_id, time.clock.day(), time.clock.tick()))
	if error.is_empty() and company.acquisitions.sold and not was_sold:
		sold.emit()
	return error


func pitch(investor_id: StringName, style_id: StringName) -> PitchOutcome:
	var outcome: PitchOutcome = company.pitch(investor_id, style_id, time.clock.day(), time.clock.tick())
	if outcome.error.is_empty():
		_notify("")
	return outcome


func buy_street_item(shop_id: StringName, item_id: StringName) -> StreetOutcome:
	var outcome: StreetOutcome = company.buy_street_item(shop_id, item_id, time.clock.day(), time.clock.tick())
	if outcome.error.is_empty():
		_notify("")
	return outcome


func post_on_feed(id: StringName) -> String:
	return _notify(company.post_on_feed(id, time.clock.day()))


func buy_megaproject(id: StringName) -> String:
	return _notify(company.buy_megaproject(id, time.clock.tick()))


func build_tower_floor(index: int, option_id: StringName) -> String:
	return _notify(company.tower.start(company, index, option_id, time.clock.day(), time.clock.tick()))


# --- Atelier de robots ---------------------------------------------------------

func design_robot(name: String, chassis_id: StringName, job_id: StringName, model_id: StringName, quant_id: StringName) -> String:
	return _notify(company.robots.design(company, name, chassis_id, job_id, model_id, quant_id))


func build_robots(line_id: int, count: int) -> String:
	return _notify(WorkshopDesk.build_robots(company, line_id, count, time.clock.day(), time.clock.tick()))


func set_robot_job(line_id: int, job_id: StringName) -> String:
	return _notify(company.robots.set_job(company, line_id, job_id))


func reflash_robots(line_id: int, model_id: StringName, quant_id: StringName) -> String:
	return _notify(company.robots.reflash(company, line_id, model_id, quant_id))


func accept_retail_order(order_id: int) -> String:
	return _notify(company.store.retail.accept(order_id))


func decline_retail_order(order_id: int) -> String:
	return _notify(company.store.retail.decline(order_id))


func accept_fleet_order(order_id: int, line_id: int) -> String:
	return _notify(company.robots.fleet.accept(company, order_id, line_id))


func decline_fleet_order(order_id: int) -> String:
	return _notify(company.robots.fleet.decline(order_id))


func open_agency(id: StringName) -> String:
	return _notify(company.robots.agencies.open_agency(company, id, time.clock.tick()))


func close_agency(id: StringName) -> String:
	return _notify(company.robots.agencies.close_agency(company, id, time.clock.tick()))


func scrap_robots(line_id: int) -> String:
	return _notify(company.robots.scrap(company, line_id, time.clock.tick()))


# --- Agents IA -----------------------------------------------------------------

func launch_agent(name: String, role_id: StringName, deployment_id: StringName, autonomy_id: StringName,
		tools: Array[StringName]) -> String:
	return _notify(company.agents.launch(company, name, role_id, deployment_id, autonomy_id, tools, time.clock.tick()))


func set_agent_autonomy(agent_id: int, autonomy_id: StringName) -> String:
	return _notify(company.agents.set_autonomy(company, agent_id, autonomy_id))


func set_agent_active(agent_id: int, active: bool) -> String:
	return _notify(company.agents.set_active(agent_id, active))


func remove_agent(agent_id: int) -> String:
	return _notify(company.agents.remove(agent_id))


# --- Assistants et gadgets grand public ---------------------------------------

func launch_assistant(name: String, persona_id: StringName, skills: Array[StringName], deployment_id: StringName,
		price_cents: int) -> String:
	return _notify(AssistantDesk.launch(company, name, persona_id, skills, deployment_id, price_cents, time.clock.tick(),
			time.clock.day()))


func set_assistant_price(assistant_id: int, price_cents: int) -> String:
	return _notify(AssistantDesk.set_price(company, assistant_id, price_cents))


func set_assistant_online(assistant_id: int, online: bool) -> String:
	return _notify(AssistantDesk.set_online(company, assistant_id, online))


func move_assistant(assistant_id: int, deployment_id: StringName) -> String:
	return _notify(AssistantDesk.move(company, assistant_id, deployment_id))


func remove_assistant(assistant_id: int) -> String:
	return _notify(AssistantDesk.remove(company, assistant_id))


func design_gadget(name: String, form_id: StringName, options: Array[StringName], assistant_id: int,
		price_cents: int) -> String:
	return _notify(GadgetDesk.design(company, name, form_id, options, assistant_id, price_cents, time.clock.tick(),
			time.clock.day()))


func order_gadgets(gadget_id: int, units: int) -> String:
	return _notify(GadgetDesk.order(company, gadget_id, units, time.clock.day(), time.clock.tick()))


func set_gadget_price(gadget_id: int, price_cents: int) -> String:
	return _notify(GadgetDesk.set_price(company, gadget_id, price_cents))


func set_gadget_on_sale(gadget_id: int, on_sale: bool) -> String:
	return _notify(GadgetDesk.set_on_sale(company, gadget_id, on_sale))


func remove_gadget(gadget_id: int) -> String:
	return _notify(GadgetDesk.remove(company, gadget_id))


func hire(candidate_id: int) -> String:
	return _notify(company.hire(candidate_id, time.clock.day()))


func fire(employee_id: int) -> String:
	return _notify(company.fire(employee_id, time.clock.tick()))


func throw_party() -> String:
	return _notify(company.throw_party(time.clock.day(), time.clock.tick()))


func move_contract(contract_id: int, deployment_id: StringName) -> String:
	return _notify(company.move_contract(contract_id, deployment_id))


func start_training(plan: TrainingPlan) -> String:
	return _notify(company.lab.start(plan, company, time.clock.day(), time.clock.tick()))


func cancel_training() -> String:
	return _notify(company.lab.cancel())


## Met en ligne l'API ou le chatbot (Products.API ou Products.CHAT) sur une machine.
func launch_product(product: StringName, deployment_id: StringName) -> String:
	return _notify(company.products.launch(company, product, deployment_id))


func stop_product(product: StringName) -> String:
	return _notify(company.products.stop(product))


func set_api_price(price_cents: int) -> String:
	return _notify(company.products.set_api_price(data.products, price_cents))


func set_api_quota(quota: int) -> String:
	return _notify(company.products.set_api_quota(data.products, quota))


func set_chat_price(price_cents: int) -> String:
	return _notify(company.products.set_chat_price(data.products, price_cents))


func set_chat_quota(quota: int) -> String:
	return _notify(company.products.set_chat_quota(data.products, quota))


func take_loan(offer_id: StringName) -> String:
	return _notify(company.take_loan(offer_id, time.clock.tick()))


## Sauvegarde la partie dans un emplacement, qui devient celui de la sauvegarde automatique.
func save_game(slot: int) -> String:
	var error: String = slots.write(slot, _encode())
	if error.is_empty():
		active_slot = slot
		changed.emit()
	return error


func load_game(slot: int) -> String:
	if not slots.exists(slot):
		return "Cet emplacement est vide."
	var errors: Array[String] = []
	var game: SavedGame = SaveCodec.decode(slots.read(slot), data, errors)
	if game == null:
		return errors[0] if not errors.is_empty() else "Sauvegarde illisible."
	company = game.company
	loaded_world = game.world
	last_report = null
	active_slot = slot
	time.jump_to(game.clock.tick())
	loaded.emit()
	changed.emit()
	return ""


func delete_save(slot: int) -> void:
	slots.delete(slot)
	if active_slot == slot:
		active_slot = 0
	changed.emit()


## Le plus récent des emplacements remplis, ou 0.
func latest_slot() -> int:
	return slots.latest()


func read_mail(message_id: int) -> void:
	company.mailbox.mark_read(message_id)
	changed.emit()


func read_all_mail() -> void:
	company.mailbox.mark_all_read()
	changed.emit()


func _encode() -> Dictionary:
	var world: Dictionary = {}
	if world_provider.is_valid():
		var provided: Variant = world_provider.call()
		if provided is Dictionary:
			world = provided
	return SaveCodec.encode(company, time.clock, int(Time.get_unix_time_from_system()), world)


func _notify(error: String) -> String:
	if error.is_empty():
		_announce_goals(company.check_goals(time.clock.day(), time.clock.tick()))
		_announce_achievements()
		changed.emit()
	return error


func _announce_achievements() -> void:
	for achievement: AchievementDef in company.check_achievements(time.clock.day()):
		achievement_unlocked.emit(achievement)


func _announce_goals(goals: Array[GoalDef]) -> void:
	for goal: GoalDef in goals:
		goal_completed.emit(goal)
		if goal.victory:
			won.emit(goal)


func _on_day_started(day: int) -> void:
	last_report = company.end_day(day - 1, time.clock.tick())
	if active_slot > 0 and not last_report.bankrupt:
		slots.write(active_slot, _encode())
	day_closed.emit(last_report)
	changed.emit()
	_announce_goals(last_report.goals_completed)
	_announce_achievements()
	if last_report.bankrupt:
		bankrupted.emit(last_report)
