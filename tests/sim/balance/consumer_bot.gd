extends RefCounted
## Complément du joueur automatique : il vend aussi un assistant IA au public
## dès le palier Startup, puis une breloque porte-clés, et recommande un lot
## quand le stock baisse. Pour vérifier que ces produits ne cassent pas
## l'économie (ni trop faibles, ni trop forts).

const SKILLS: Array[StringName] = [&"agenda", &"courses"]
const OPTIONS: Array[StringName] = [&"oled", &"doudou"]
const BATCH: int = 200


func play_day(company: Company, day: int, tick: int) -> void:
	var store: ConsumerStore = company.store
	if store.assistants.is_empty():
		var machine: Deployment = _best_machine(company)
		if machine != null:
			AssistantDesk.launch(company, "Brioche", &"pote", SKILLS, machine.id,
					company.data.consumer.assistants.default_price_cents, tick, day)
		return
	var assistant: ConsumerAssistant = store.assistants[0]
	if not assistant.online or assistant.last_status != "En ligne":
		var machine: Deployment = _best_machine(company)
		if machine != null and machine.id != assistant.deployment_id:
			AssistantDesk.move(company, assistant.id, machine.id)
			AssistantDesk.set_online(company, assistant.id, true)
	var settings: GadgetSettings = company.data.consumer.gadgets
	if store.gadgets.is_empty():
		if company.ledger.balance_cents() > settings.design_cents * 4:
			var price: int = GadgetDesk.price_steps_cents(settings, &"breloque", OPTIONS)[3]
			GadgetDesk.design(company, "Bibou", &"breloque", OPTIONS, assistant.id, price, tick, day)
		return
	var gadget: Gadget = store.gadgets[0]
	var cost: int = ConsumerMarket.batch_cost_cents(settings, gadget, BATCH)
	if gadget.stock < 40 and gadget.building() == 0 and company.ledger.balance_cents() > cost * 3:
		GadgetDesk.order(company, gadget.id, BATCH, day, tick)


## Machine louée qui sert le meilleur modèle, sinon le PC du garage.
func _best_machine(company: Company) -> Deployment:
	var best: Deployment = null
	var best_quality: float = 0.0
	for deployment: Deployment in company.deployments():
		if not deployment.is_serving():
			continue
		var quality: float = company.products.quality_on(company, deployment.id) * (2.0 if deployment.is_rented() else 1.0)
		if quality > best_quality:
			best = deployment
			best_quality = quality
	return best
