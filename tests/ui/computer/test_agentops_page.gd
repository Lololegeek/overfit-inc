extends GutTest
## Intégration : l'appli AgentOps du PC, du lancement d'un agent à sa pause.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _session() -> GameSession:
	return _main.get_node("GameSession") as GameSession


func test_launch_then_pause_an_agent() -> void:
	var session: GameSession = _session()
	assert_eq(session.company.deploy(Company.HOME_DEPLOYMENT, &"qwan_2_5_7b", &"q4"), "")
	var window: OsWindow = (_main.get_node("ComputerOverlay") as ComputerOverlay).open_app(OsApps.AGENTOPS)
	await wait_process_frames(2)
	var launch: Button = window.find_child("Launch", true, false) as Button
	assert_not_null(launch, "Une machine sert un modèle : le formulaire est prêt.")
	launch.pressed.emit()
	await wait_process_frames(2)
	assert_eq(session.company.agents.agents.size(), 1)
	var agent: Agent = session.company.agents.agents[0]
	(window.find_child("Toggle_%d" % agent.id, true, false) as Button).pressed.emit()
	assert_false(agent.active)
