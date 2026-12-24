extends GutTest
## Données du monde 3D : décors, intérieurs des lieux et rue se chargent sans
## erreur et se tiennent entre eux (chaque lieu a son intérieur et sa façade,
## chaque boutique sa devanture).

var _world: WorldData
var _game: GameData


func before_all() -> void:
	_world = WorldData.load_all()
	_game = GameData.load_all()


func test_world_data_is_valid() -> void:
	assert_true(_world.is_valid(), "\n".join(_world.errors()))
	assert_gte(_world.props.size(), 60, "Il faut beaucoup de modèles 3D.")


func test_every_site_has_an_interior_and_a_facade() -> void:
	for site: SiteDef in _game.infra.sites:
		if site.id == _game.infra.home_site().id:
			continue
		assert_not_null(_world.offices.find(site.id), "Pas d'intérieur pour %s" % site.id)
		assert_not_null(_world.street.find_ref(&"site", site.id), "Pas de façade pour %s" % site.id)


func test_every_shop_has_a_storefront() -> void:
	for shop: StreetShop in _game.street.shops:
		var storefront: BuildingDef = _world.street.find_ref(&"shop", shop.id)
		if storefront == null:
			storefront = _world.street.find_ref(&"squat", shop.id)
		assert_not_null(storefront, "Pas de devanture pour %s" % shop.id)
	for kind: StringName in [&"shop", &"squat"]:
		for building: BuildingDef in _world.street.find_kind(kind):
			assert_not_null(_game.street.find_shop(building.ref), "Boutique inconnue %s" % building.ref)


func test_buildings_stay_inside_the_street() -> void:
	for building: BuildingDef in _world.street.buildings:
		var half: float = building.size.x * 0.5
		assert_lte(absf(building.position.x) + half, _world.street.bounds.end.x, building.id)
		assert_true(_world.street.bounds.has_point(Vector2(building.door_front().x, building.door_front().z)),
				"La porte de %s doit être dans la rue" % building.id)


func test_solid_prop_gets_a_collision_and_rows_use_multimesh() -> void:
	var desk: PropDef = _world.props.find(&"desk")
	var node: Node3D = PropBuilder.build(desk)
	assert_not_null(node.get_node_or_null("Collision"))
	node.free()
	var rack: PropDef = _world.props.find(&"rack")
	var spots: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3(1.2, 0, 0)),
			Transform3D(Basis.IDENTITY, Vector3(2.4, 0, 0))]
	var row: Node3D = PropBuilder.build_row(rack, Color(0, 0, 0, 0), spots)
	var first: MultiMeshInstance3D = row.get_child(0) as MultiMeshInstance3D
	assert_not_null(first)
	assert_eq(first.multimesh.instance_count, 3)
	assert_eq(row.get_node("Collision").get_child_count(), 3)
	row.free()


func test_office_has_a_computer_and_a_way_out() -> void:
	var office: Node3D = OfficeBuilder.build(_world.offices.find(&"tower"), "La tour", _world.props)
	add_child_autofree(office)
	var use: Interactable = office.get_node("Computer/Use") as Interactable
	assert_eq(use.action, &"use_computer")
	assert_eq(use.get_meta(OfficeBuilder.SITE_META), &"tower")
	assert_not_null(use.view_anchor)
	assert_eq((office.get_node("Door/Leave") as Interactable).action, &"leave_office")
	assert_gt(office.get_node("Talks").get_child_count(), 0)


func test_every_office_has_its_walls_and_readable_posters() -> void:
	for site_id: StringName in _world.offices.site_ids():
		var def: OfficeDef = _world.offices.find(site_id)
		var office: Node3D = OfficeBuilder.build(def, "Un lieu", _world.props)
		add_child_autofree(office)
		var windows: int = office.get_node("Windows").get_child_count()
		if def.style.view == WindowView.NONE:
			assert_eq(windows, 0, "%s n'a pas de fenêtre" % site_id)
		else:
			assert_gt(windows, 0, "%s a des fenêtres" % site_id)
		for sign_def: SignDef in def.signs:
			# Une affiche rentrée dans le mur ne se voit pas.
			var inside: Vector3 = def.size * 0.5 - Vector3.ONE * (OfficeShell.WALL * 0.5 + 0.015)
			assert_true(absf(sign_def.position.x) <= inside.x and absf(sign_def.position.z) <= inside.z,
					"%s : « %s »" % [site_id, sign_def.text])


func test_window_views_follow_the_day() -> void:
	var view: ShaderMaterial = WindowView.material(&"lake")
	WindowView.apply_hour(13.0)
	assert_eq(float(view.get_shader_parameter("day_amount")), 1.0)
	WindowView.apply_hour(23.0)
	assert_eq(float(view.get_shader_parameter("day_amount")), 0.0)


func test_street_builds_with_doors_counters_and_talks() -> void:
	var street: Node3D = StreetBuilder.build(_world.street, _world.props)
	add_child_autofree(street)
	var garage: Interactable = street.get_node("Buildings/Building_garage/Door") as Interactable
	assert_eq(garage.action, &"enter_garage")
	var shop: Interactable = street.get_node("Buildings/Building_shop_kebab_prompt/Interior/Vendor") as Interactable
	assert_eq(shop.action, &"open_shop")
	assert_eq(shop.get_meta(BuildingBuilder.REF_META), &"kebab_prompt")
	assert_gte(street.get_node("Talks").get_child_count(), 10)


func test_car_physics_accelerates_turns_and_brakes() -> void:
	var physics: CarPhysics = CarPhysics.new()
	for frame: int in 120:
		physics.step(1.0, 0.0, 1.0 / 60.0)
	assert_gt(physics.kmh(), 25)
	assert_lte(physics.speed, CarPhysics.MAX_SPEED)
	assert_ne(physics.step(1.0, 1.0, 1.0 / 60.0), 0.0, "On tourne quand on roule.")
	for frame: int in 120:
		physics.step(-1.0, 0.0, 1.0 / 60.0)
	assert_lt(physics.speed, 0.0, "En insistant sur le frein, on finit en marche arrière.")
	var parked: CarPhysics = CarPhysics.new()
	assert_eq(parked.step(0.0, 1.0, 0.1), 0.0, "À l'arrêt, le volant ne fait pas tourner la voiture.")
