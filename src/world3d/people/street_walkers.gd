class_name StreetWalkers
extends Node3D
## Les passants de la rue (StreetWalker) : créés au chargement, animés tant
## que la rue est affichée. Enfant de la rue : tout est dans son repère.

var _walkers: Array[StreetWalker] = []


func setup(street: StreetDef, catalog: PeopleCatalog, seed_value: int = -1) -> void:
	name = "Walkers"
	var config: WalkerDef = catalog.walkers
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var lanes: SidewalkLanes = SidewalkLanes.plan(street, config)
	for index: int in config.count:
		var look: PersonLook = catalog.find(config.looks[index % config.looks.size()])
		var spot: Vector2 = lanes.random_spot(rng)
		if look == null or is_nan(spot.x):
			continue
		var walker: StreetWalker = StreetWalker.new()
		walker.setup(look, lanes, spot, 1.0 if rng.randf() < 0.5 else -1.0,
				rng.randf_range(config.min_speed, config.max_speed), config.lines, config.pause_rate, rng)
		add_child(walker)
		_walkers.append(walker)
	_spawn_couriers(config.courier, catalog, lanes, rng)


func _spawn_couriers(courier: CourierDef, catalog: PeopleCatalog, lanes: SidewalkLanes,
		rng: RandomNumberGenerator) -> void:
	var look: PersonLook = catalog.find(courier.look)
	if look == null:
		return
	for index: int in courier.count:
		var spot: Vector2 = lanes.random_spot(rng)
		if is_nan(spot.x):
			continue
		var runner: StreetWalker = StreetWalker.new()
		runner.make_courier()
		runner.setup(look, lanes, spot, 1.0 if index % 2 == 0 else -1.0, courier.speed, courier.shouts, 0.0, rng)
		runner.name = "Courier"
		add_child(runner, true)
		_walkers.append(runner)


func walkers() -> Array[StreetWalker]:
	return _walkers


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var player: Vector3 = to_local(camera.global_position) if camera != null else Vector3(INF, 0, INF)
	for walker: StreetWalker in _walkers:
		walker.advance(delta, player)
