class_name ConsumerStore
extends RefCounted
## Les produits grand public de l'entreprise : les assistants IA vendus en
## abonnement (appli Persona) et les gadgets IA fabriqués pour les héberger
## (appli Bidule). Les assistants tournent sur les machines du joueur, comme
## l'API et le chatbot, et partagent leur charge avec les contrats.

const RNG_SALT: int = 0x0C05

var assistants: Array[ConsumerAssistant] = []
var gadgets: Array[Gadget] = []
var rng: RngService
var next_assistant_id: int = 1
var next_gadget_id: int = 1
## Commandes de lots des revendeurs.
var retail: RetailOrders


static func create(seed_value: int) -> ConsumerStore:
	var store: ConsumerStore = ConsumerStore.new()
	store.rng = RngService.new(seed_value ^ RNG_SALT)
	store.retail = RetailOrders.create(seed_value)
	return store


# --- Lecture ------------------------------------------------------------------

func find_assistant(assistant_id: int) -> ConsumerAssistant:
	for assistant: ConsumerAssistant in assistants:
		if assistant.id == assistant_id:
			return assistant
	return null


func find_gadget(gadget_id: int) -> Gadget:
	for gadget: Gadget in gadgets:
		if gadget.id == gadget_id:
			return gadget
	return null


func load_slots_on(deployment_id: StringName) -> int:
	var total: int = 0
	for assistant: ConsumerAssistant in assistants:
		if assistant.online and assistant.deployment_id == deployment_id:
			total += assistant.load_slots
	return total


func kv_tokens_on(settings: ConsumerSettings, deployment_id: StringName) -> int:
	return load_slots_on(deployment_id) * settings.assistants.tokens_per_message()


## Abonnements en cours et ventes de gadgets de la veille.
func daily_revenue_cents() -> int:
	var total: int = 0
	for assistant: ConsumerAssistant in assistants:
		total += assistant.daily_revenue_cents()
	for gadget: Gadget in gadgets:
		total += gadget.last_revenue_cents if gadget.on_sale else 0
	return total


func subscribers() -> int:
	var total: float = 0.0
	for assistant: ConsumerAssistant in assistants:
		total += assistant.users
	return roundi(total)


func gadgets_sold() -> int:
	var total: int = 0
	for gadget: Gadget in gadgets:
		total += gadget.sold_total
	return total


func random_name(settings: AssistantSettings) -> String:
	return Provider.pick_line(settings.names, rng) if not settings.names.is_empty() else "Assistant"


func random_gadget_name(settings: GadgetSettings) -> String:
	return Provider.pick_line(settings.names, rng) if not settings.names.is_empty() else "Gadget"


## Une machine vendue ou rendue : ses assistants passent hors ligne.
func orphan(deployment_id: StringName) -> void:
	for assistant: ConsumerAssistant in assistants:
		if assistant.deployment_id == deployment_id:
			assistant.online = false
			assistant.load_slots = 0
			assistant.last_status = "Machine disparue : hors ligne"


# --- Temps --------------------------------------------------------------------

func end_day(company: Company, day: int, tick: int, report: DayReport) -> void:
	GadgetDesk.end_day(company, self, day, tick, report)
	AssistantDesk.end_day(company, self, tick, report)


# --- Sauvegarde ---------------------------------------------------------------

func to_dict() -> Dictionary:
	var raw_assistants: Array[Dictionary] = []
	for assistant: ConsumerAssistant in assistants:
		raw_assistants.append(assistant.to_dict())
	var raw_gadgets: Array[Dictionary] = []
	for gadget: Gadget in gadgets:
		raw_gadgets.append(gadget.to_dict())
	return {
		"assistants": raw_assistants, "gadgets": raw_gadgets, "next_assistant_id": next_assistant_id,
		"next_gadget_id": next_gadget_id, "rng": rng.to_dict(), "retail": retail.to_dict(),
	}


func load_dict(data: Dictionary) -> void:
	assistants.clear()
	for raw: Dictionary in SaveRead.dicts(data, "assistants"):
		assistants.append(ConsumerAssistant.from_dict(raw))
	gadgets.clear()
	for raw: Dictionary in SaveRead.dicts(data, "gadgets"):
		gadgets.append(Gadget.from_dict(raw))
	next_assistant_id = SaveRead.int_of(data, "next_assistant_id", assistants.size() + 1)
	next_gadget_id = SaveRead.int_of(data, "next_gadget_id", gadgets.size() + 1)
	if data.has("rng"):
		rng = RngService.from_dict(SaveRead.dict(data, "rng"))
	if data.has("retail"):
		retail.load_dict(SaveRead.dict(data, "retail"))
