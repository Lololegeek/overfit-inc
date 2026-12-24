extends GutTest
## Retours sonores : quel son pour quelle notification, et le joueur qui fait
## du bruit en marchant.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")


func test_each_toast_gets_its_sound() -> void:
	assert_eq(FeedbackSounds.for_toast("Objectif atteint : Tenir une semaine (rien)"), &"goal")
	assert_eq(FeedbackSounds.for_toast("Trophée débloqué : Neuf saisons"), &"trophy")
	assert_eq(FeedbackSounds.for_toast("Nouvelle appli sur le PC : Labo. Entraîner vos propres modèles."), &"unlock")
	assert_eq(FeedbackSounds.for_toast("Niveau 3 : Bricoleur de GPU. Nouveau : Overfit Cloud."), &"trophy")
	assert_eq(FeedbackSounds.for_toast("Panne : le serveur a pris feu"), &"error")
	assert_eq(FeedbackSounds.for_toast("Bilan du jour : +120 €"), &"notify")
	assert_eq(FeedbackSounds.for_app_message("Contrat signé avec Gogol.", false), &"cash")
	assert_eq(FeedbackSounds.for_app_message("Pas assez d'argent.", true), &"error")


func test_every_feedback_sound_exists() -> void:
	for sound: StringName in FeedbackSounds.VOLUMES:
		assert_true(SoundLibrary.exists(sound), "son manquant : %s" % sound)
	for sound: StringName in PlayerFootsteps.SOUNDS:
		assert_true(SoundLibrary.exists(sound), "son manquant : %s" % sound)
	assert_true(SoundLibrary.exists(&"hum_loop"))


func test_the_same_sound_does_not_stack() -> void:
	var sounds: FeedbackSounds = FeedbackSounds.new()
	add_child_autofree(sounds)
	sounds.play(&"notify")
	sounds.play(&"notify")
	sounds.play(&"goal")
	assert_eq(sounds.history, [&"notify", &"goal"] as Array[StringName])


func test_steps_follow_the_distance_walked_on_the_ground() -> void:
	var steps: PlayerFootsteps = PlayerFootsteps.new()
	add_child_autofree(steps)
	for i: int in 30:
		steps.advance(0.1, true)
	assert_eq(steps.steps, 4, "3 m de marche, un pas tous les 0,72 m")
	steps.advance(5.0, false)
	assert_eq(steps.steps, 4, "rien en voiture ou en l'air")


func test_game_plays_sounds_for_toasts_and_windows() -> void:
	var main: Node3D = MAIN_SCENE.instantiate() as Node3D
	main.set("show_title", false)
	add_child_autofree(main)
	await wait_physics_frames(2)
	var sounds: FeedbackSounds = main.get_node("FeedbackSounds") as FeedbackSounds
	(main.get_node("GameHud") as GameHud).show_toast("Trophée débloqué : test")
	assert_has(sounds.history, &"trophy")
	(main.get_node("Garage/Interactables/Computer") as Interactable).interact()
	assert_has(sounds.history, &"ui_click", "un clic quand on interagit")
	var overlay: ComputerOverlay = main.get_node("ComputerOverlay") as ComputerOverlay
	var window: OsWindow = overlay.open_app(OsApps.BANK)
	assert_has(sounds.history, &"ui_open")
	overlay.windows().close_window(window)
	assert_has(sounds.history, &"ui_close")
	assert_not_null(main.get_node_or_null("Garage/ServerRack/Sound_hum_loop"), "les serveurs du garage soufflent")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
