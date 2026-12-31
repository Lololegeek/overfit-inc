extends GutTest
## Intégration : l'appli Gratte-Cloud, du choix d'un étage au lancement du
## chantier, et l'ouverture d'une agence depuis RoboFab.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func before_each() -> void:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	var company: Company = _session().company
	company.goals.enabled = false
	company.tier.index = 4
	company.ledger.credit(100_000_000_00, &"test", "test", 0)
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()


func after_each() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false


func _session() -> GameSession:
	return _main.get_node("GameSession") as GameSession


func _open(app: StringName) -> OsWindow:
	return (_main.get_node("ComputerOverlay") as ComputerOverlay).open_app(app)


func test_build_a_floor_from_the_app() -> void:
	var window: OsWindow = _open(OsApps.GRATTE_CLOUD)
	await wait_process_frames(2)
	var option: TowerOptionDef = _session().data.tower.floors[0].options[1]
	var build: Button = window.find_child("Build_%s" % option.id, true, false) as Button
	assert_not_null(build)
	assert_false(build.disabled)
	build.pressed.emit()
	await wait_process_frames(2)
	assert_eq(_session().company.tower.site_option, option.id)
	assert_not_null(window.find_child("Site", true, false), "Le chantier s'affiche.")


func test_the_street_follows_what_was_paid() -> void:
	var world: WorldController = _main.get_node("World") as WorldController
	var company: Company = _session().company
	world.fades = false
	world.zones.street()
	assert_eq(_session().build_tower_floor(0, _session().data.tower.floors[0].options[0].id), "")
	assert_eq(_session().buy_megaproject(&"founder_statue"), "")
	await wait_process_frames(2)
	assert_true(world.tower_site().is_building(), "La grue se met au travail tout de suite.")
	assert_not_null(world.follies().find(&"founder_statue"))
	for day: int in 12:
		company.end_day(day, (day + 1) * 1440)
	_session().changed.emit()
	await wait_process_frames(2)
	assert_eq(world.tower_site().floor_count(), 1)
	assert_false(world.tower_site().is_building())


func test_open_then_close_an_agency() -> void:
	var window: OsWindow = _open(OsApps.ROBOFAB)
	await wait_process_frames(2)
	var open: Button = window.find_child("OpenAgency_lille", true, false) as Button
	assert_not_null(open)
	open.pressed.emit()
	await wait_process_frames(2)
	assert_true(_session().company.robots.agencies.is_open(&"lille"))
	(window.find_child("CloseAgency_lille", true, false) as Button).pressed.emit()
	assert_false(_session().company.robots.agencies.is_open(&"lille"))
