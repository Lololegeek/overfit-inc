extends GutTest
## Sons : les fichiers existent et les boucles bouclent, un son en boucle se
## tait quand sa zone est cachée, le feu de poubelle crépite, et la voiture
## n'a son moteur que pendant qu'on conduit.

const SOUNDS: Array[StringName] = [&"city_loop", &"fire_loop", &"dj_loop", &"engine_loop", &"horn", &"scream",
		&"thud", &"car_alarm", &"wings"]


func test_every_sound_exists_and_loops_when_named_so() -> void:
	for sound: StringName in SOUNDS:
		var stream: AudioStreamWAV = SoundLibrary.stream(sound) as AudioStreamWAV
		assert_not_null(stream, "Son manquant : %s" % sound)
		if stream == null:
			continue
		var loops: bool = stream.loop_mode != AudioStreamWAV.LOOP_DISABLED
		assert_eq(loops, String(sound).ends_with("_loop"), "Boucle mal réglée : %s" % sound)


func test_looping_sound_stops_when_hidden() -> void:
	var zone: Node3D = Node3D.new()
	add_child_autofree(zone)
	var loop: LoopingSound = LoopingSound.create(&"fire_loop", true, -6.0)
	zone.add_child(loop)
	assert_true(loop.is_playing(), "Visible : le feu crépite")
	zone.visible = false
	assert_false(loop.is_playing(), "Zone cachée : silence")
	zone.visible = true
	assert_true(loop.is_playing())
	loop.set_enabled(false)
	assert_false(loop.is_playing())


func test_fire_props_carry_their_sound() -> void:
	var world: WorldData = WorldData.load_all()
	assert_eq(world.props.find(&"bin_fire").sound, &"fire_loop")
	assert_eq(world.props.find(&"boombox").sound, &"dj_loop")
	var fire: Node3D = PropBuilder.build(world.props.find(&"bin_fire"))
	add_child_autofree(fire)
	assert_not_null(fire.get_node_or_null("Sound_fire_loop"))


func test_car_engine_runs_only_while_driving() -> void:
	var world: WorldData = WorldData.load_all()
	var car: OverfitCar = OverfitCar.create(world.props, Color.PURPLE)
	add_child_autofree(car)
	var engine: LoopingSound = car.get_node("Sound_engine_loop")
	assert_false(engine.is_playing(), "Voiture garée : moteur coupé")
	car.start_driving()
	assert_true(engine.is_playing())
	car.stop_driving()
	assert_false(engine.is_playing())
