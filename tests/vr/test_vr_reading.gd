extends GutTest
## Lire dans le casque : des lettres assez grosses, des pages qui tiennent dans
## l'écran, et l'écran net confié au casque quand il sait le faire.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")
const COMFORT_PATH: String = "user://test_reading.cfg"
## Hauteurs de ligne minimales, en degrés, pour lire sans plisser les yeux.
const SMALLEST: float = 0.9
const COMMON: float = 1.1

var _vr: VrGame
var _main: Node3D
var _headset: FakeHeadset


func before_each() -> void:
	_headset = FakeHeadset.new()
	_headset.look(Vector3(0, 1.65, 0), 0.0)
	_vr = VrGame.new()
	_vr.first_scene = ""
	_vr.comfort_path = COMFORT_PATH
	add_child_autofree(_vr)
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	_vr.display.canvas.add_child(_main)
	await wait_process_frames(3)
	(_main.get("_prologue") as PrologueDirector).skip()


func after_each() -> void:
	_headset.remove()
	VrMode.stop()
	get_tree().paused = false


static func _degrees(pixels: float, meters_per_pixel: float, distance: float) -> float:
	return rad_to_deg(atan(pixels * meters_per_pixel / distance))


func test_letters_are_big_enough_on_every_screen() -> void:
	assert_gt(_degrees(OsStyle.SIZE_TINY, VrDisplay.PANEL_PIXEL, VrDisplay.PANEL_DISTANCE), SMALLEST, "PC, mentions")
	assert_gt(_degrees(OsStyle.SIZE_SMALL, VrDisplay.PANEL_PIXEL, VrDisplay.PANEL_DISTANCE), COMMON, "PC, textes")
	assert_gt(_degrees(OsStyle.SIZE_SMALL, VrDisplay.NOTE_PIXEL, VrDisplay.NOTE_DISTANCE), COMMON, "messages")
	assert_gt(_degrees(OsStyle.SIZE_SMALL, VrWatch.PIXEL, 0.4), COMMON, "montre")
	assert_gt(_degrees(OsStyle.SIZE_SMALL, VrBench.PANEL_PIXEL, 1.0), COMMON, "établi")


func test_every_app_fits_the_headset_screen() -> void:
	(_main.get_node("Garage/Interactables/Computer") as Interactable).interact()
	var overlay: ComputerOverlay = _main.get_node("ComputerOverlay") as ComputerOverlay
	for app: OsApp in OsApps.all():
		var window: OsWindow = overlay.open_app(app.id)
		await wait_process_frames(2)
		assert_true(window.maximized, "%s en plein écran" % app.id)
		assert_lte(window.get_combined_minimum_size().x, float(VrDisplay.CANVAS.x), "%s tient en largeur" % app.id)


func test_the_comfort_panel_scrolls_but_keeps_its_way_out() -> void:
	_vr.open_menu()
	await wait_process_frames(2)
	var menu: PauseMenu = _main.get_node("PauseMenu") as PauseMenu
	menu.show_comfort()
	await wait_process_frames(3)
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(VrDisplay.CANVAS))
	assert_true(screen.encloses(menu.comfort_panel().get_global_rect()), "le panneau tient dans l'écran")
	assert_true(screen.encloses((menu.comfort_panel().find_child("Back", true, false) as Control).get_global_rect()))


func test_the_title_menu_stays_clear_of_the_news() -> void:
	var title: TitleScreen = TitleScreen.new()
	_vr.display.canvas.add_child(title)
	title.visible = true
	await wait_process_frames(3)
	var news: Rect2 = (title.find_child("News", true, false) as Control).get_global_rect()
	var play: Rect2 = (title.find_child("NewGameButton", true, false) as Control).get_global_rect()
	assert_false(news.intersects(play), "le menu ne passe pas sous les nouveautés")
	assert_gte(play.position.x, 0.0)
	title.queue_free()


func test_messages_never_leak_into_the_bench_panels() -> void:
	var hud: GameHud = _vr.display.hud()
	var bench: BenchHud = ((_main.get_node("World") as WorldController).bench as AssemblyBench).hud
	bench.visible = true
	for i: int in 3:
		hud.toasts().push("Message d'essai numéro %d, assez long pour prendre toute la largeur de sa carte." % i)
	await wait_process_frames(3)
	for card: Node in hud.toasts().get_children():
		var shown: Rect2 = (card as Control).get_global_rect()
		assert_false(shown.intersects(bench.steps_rect()), "liste de montage")
		assert_false(shown.intersects(bench.advice_rect()), "conseil")
		assert_false(shown.intersects(bench.buttons_rect()), "boutons")


func test_without_a_real_headset_the_scene_draws_the_screen() -> void:
	assert_eq(_vr.display.glasses.size(), 0)
	if not VrGlass.is_possible():
		return
	var glass: VrGlass = VrGlass.create(_vr.rig, _vr.display.panel, -2)
	_vr.add_child(glass)
	_vr.display.panel.visible = true
	for i: int in VrGlass.WARM_UP + 3:
		glass.advance()
	assert_false(_vr.display.panel.is_cut_out(), "aucun casque : rien à découper")
	glass.free()


func test_a_cut_out_screen_still_answers_the_finger() -> void:
	var panel: VrScreen = _vr.display.panel
	panel.visible = true
	panel.set_cut_out(true, VrGlass.SOLID)
	assert_true(panel.is_cut_out())
	assert_false(panel.hit(panel.global_position + panel.global_basis.z, -panel.global_basis.z).is_empty())
	panel.set_cut_out(false)
	assert_false(panel.is_cut_out())
