extends GutTest
## Intégration : l'appli RoboFab du PC, de la conception d'un robot à sa
## fabrication, dans la scène de jeu complète.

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


func _overlay() -> ComputerOverlay:
	return _main.get_node("ComputerOverlay") as ComputerOverlay


func test_design_then_build_a_robot() -> void:
	var window: OsWindow = _overlay().open_app(OsApps.ROBOFAB)
	await wait_process_frames(2)
	var create: Button = window.find_child("Create", true, false) as Button
	assert_not_null(create, "Le formulaire propose de créer une gamme.")
	var preview: Label = window.find_child("Preview", true, false) as Label
	assert_string_contains(preview.text, "par robot et par jour")
	create.pressed.emit()
	await wait_process_frames(2)
	var robots: Robots = _session().company.robots
	assert_eq(robots.lines.size(), 1, "La gamme est créée avec le premier corps et le meilleur cerveau.")
	var line: RobotLine = robots.lines[0]
	assert_null(window.find_child("Build_%d_1" % line.id, true, false), "La chaîne attend un prototype.")
	(window.find_child("Prototype_%d" % line.id, true, false) as Button).pressed.emit()
	assert_not_null(_session().company.workshop.order_for_line(line.id), "Le kit part à l'établi.")
	line.prototype = true
	_session().changed.emit()
	await wait_process_frames(2)
	var build: Button = window.find_child("Build_%d_1" % line.id, true, false) as Button
	assert_not_null(build)
	build.pressed.emit()
	assert_eq(line.building(), 1, "Un robot part en fabrication.")


func test_fleet_order_offer_can_be_accepted_from_robofab() -> void:
	var company: Company = _session().company
	company.ledger.credit(10_000_000, &"test", "test", 0)
	var window: OsWindow = _overlay().open_app(OsApps.ROBOFAB)
	await wait_process_frames(2)
	(window.find_child("Create", true, false) as Button).pressed.emit()
	await wait_process_frames(2)
	var line: RobotLine = company.robots.lines[0]
	line.units = 40
	for day: int in 4:
		company.robots.fleet.end_day(company, day, 0, DayReport.new())
	var order: FleetOrder = company.robots.fleet.offers()[0]
	order.min_quality = 1.0
	_session().changed.emit()
	await wait_process_frames(2)
	var accept: Button = window.find_child("FleetAccept_%d" % order.id, true, false) as Button
	assert_not_null(accept, "l'offre s'affiche avec un bouton Accepter")
	accept.pressed.emit()
	assert_false(order.is_offer(), "commande acceptée avec la gamme proposée")
	await wait_process_frames(2)
	assert_not_null(window.find_child("Fleet_%d" % order.id, true, false), "la commande en cours reste affichée")
