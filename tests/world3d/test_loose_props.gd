extends GutTest
## Objets physiques : chargement, ramassage, lancer, et la voiture qui pousse
## les cônes au lieu de s'y arrêter.

const MAIN_SCENE: PackedScene = preload("res://src/game/main.tscn")

var _main: Node3D


func _start() -> WorldController:
	_main = MAIN_SCENE.instantiate() as Node3D
	_main.set("show_title", false)
	add_child_autofree(_main)
	await wait_physics_frames(2)
	var world: WorldController = _main.get_node("World") as WorldController
	world.fades = false
	return world


func test_catalog_loads() -> void:
	var data: WorldData = WorldData.load_all()
	assert_true(data.is_valid(), str(data.errors()))
	assert_gte(data.loose.garage.size(), 3)
	assert_gte(data.loose.street.size(), 8)


func test_loose_prop_has_a_body_and_a_handle() -> void:
	var data: WorldData = WorldData.load_all()
	var body: LooseProp = autofree(LooseProp.create(data.loose.street[0]))
	assert_eq(body.collision_layer, LooseProp.LAYER)
	assert_not_null(body.get_node("Grab") as Interactable)
	assert_string_starts_with((body.get_node("Grab") as Interactable).prompt, "Prendre")


func test_pick_up_and_throw_in_the_garage() -> void:
	var world: WorldController = await _start()
	var loose: LooseProps = _main.get_node("Garage/Loose") as LooseProps
	var item: LooseProp = loose.items()[0]
	await wait_physics_frames(20)
	assert_true(world.handle_interaction(LooseProp.GRAB_ACTION, item.get_node("Grab") as Node3D))
	var player: FirstPersonPlayer = _main.get_node("Player") as FirstPersonPlayer
	assert_true(player.grabber.is_holding())
	await wait_physics_frames(15)
	player.grabber.throw()
	assert_false(player.grabber.is_holding())
	assert_gt(item.linear_velocity.length(), 5.0, "Lancé droit devant.")


func test_heavy_cart_is_pushed_not_carried() -> void:
	var data: WorldData = WorldData.load_all()
	var cart: LooseDef = null
	for def: LooseDef in data.loose.street:
		if def.mass > LooseProp.MAX_CARRY_MASS * 0.5 and def.prop.id == &"shopping_cart":
			cart = def
	assert_not_null(cart)
	cart.mass = LooseProp.MAX_CARRY_MASS + 5.0
	assert_false(LooseProp.create(cart).can_carry())


func test_car_sends_cones_flying() -> void:
	var world: WorldController = await _start()
	(_main.get_node("Garage/Interactables/FrontDoor") as Interactable).interact()
	await wait_physics_frames(5)
	var car: OverfitCar = world.car()
	var cone: LooseProp = (world.zones.street().get_node("Loose") as LooseProps).items()[0]
	await wait_physics_frames(30)
	var start: Vector3 = cone.global_position
	car.global_position = start - Vector3(6.0, 0.0, 0.0) + Vector3(0, 0.1, 0)
	car.rotation = Vector3(0.0, PI * 0.5, 0.0)
	await wait_physics_frames(5)
	for frame: int in 90:
		car.drive(1.0, 0.0, 1.0 / 60.0)
		await wait_physics_frames(1)
	assert_gt(cone.global_position.distance_to(start), 1.5, "Le cône est parti.")
	assert_gt(car.kmh(), 15, "La voiture ne s'est pas arrêtée net contre un cône.")
