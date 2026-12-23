extends GutTest
## Intégration : les applis Persona (assistant vendu au public) et Bidule
## (gadget IA), du lancement de l'assistant à la commande d'un lot.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	var company: Company = _session().company
	company.tier.index = 1
	company.ledger.credit(200_000_00, &"test", "test", 0)
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _session() -> GameSession:
	return _main.get_node("GameSession") as GameSession


func _overlay() -> ComputerOverlay:
	return _main.get_node("ComputerOverlay") as ComputerOverlay


func test_launch_an_assistant_then_a_gadget() -> void:
	var company: Company = _session().company
	if OsFormRows.serving_machines(company).is_empty():
		assert_eq(company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4"), "")
	var persona: OsWindow = _overlay().open_app(OsApps.PERSONA)
	await wait_process_frames(2)
	var launch: Button = persona.find_child("Launch", true, false) as Button
	assert_not_null(launch, "Persona propose de lancer un assistant.")
	assert_string_contains((persona.find_child("Preview", true, false) as Label).text, "Prix juste")
	launch.pressed.emit()
	await wait_process_frames(2)
	assert_eq(company.store.assistants.size(), 1)
	var assistant: ConsumerAssistant = company.store.assistants[0]
	assert_not_null(persona.find_child("Assistant_%d" % assistant.id, true, false), "Sa carte apparaît.")
	var bidule: OsWindow = _overlay().open_app(OsApps.BIDULE)
	await wait_process_frames(2)
	var create: Button = bidule.find_child("Create", true, false) as Button
	assert_not_null(create, "Bidule propose un prototype dès qu'un assistant existe.")
	create.pressed.emit()
	await wait_process_frames(2)
	assert_eq(company.store.gadgets.size(), 1)
	var gadget: Gadget = company.store.gadgets[0]
	var order: Button = bidule.find_child("Order_%d" % gadget.id, true, false) as Button
	assert_not_null(order)
	order.pressed.emit()
	await wait_process_frames(2)
	assert_gt(gadget.building(), 0, "Un lot part à l'usine.")


func test_bidule_asks_for_an_assistant_first() -> void:
	var bidule: OsWindow = _overlay().open_app(OsApps.BIDULE)
	await wait_process_frames(2)
	assert_null(bidule.find_child("Create", true, false))
